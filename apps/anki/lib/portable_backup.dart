/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show validateAnkiMediaFilename, decodeApkg;
import 'package:crypto/crypto.dart';

/// A self-contained, versioned portable backup of a collection and its media.
///
/// The container is deliberately simple: a magic/version header, a checksummed
/// JSON manifest, then the database and media bytes in manifest order.
final class PortableBackup {
  PortableBackup(this.database, this.media);

  static const int maxBytes = 128 * 1024 * 1024;
  static const List<int> _magic = <int>[
    0x41,
    0x4e,
    0x4b,
    0x50,
    0x42,
    0x00,
    0x00,
    0x01,
  ];
  static const int _headerSize = 48;
  static const _manifestLimit = 8 * 1024 * 1024;

  final Uint8List database;
  final Map<String, Uint8List> media;

  Uint8List encode() {
    if (database.isEmpty) throw const FormatException('Empty database');
    if (media.length > 20000) throw const FormatException('Too many files');
    final names = media.keys.toList()..sort();
    final seen = <String>{};
    var total = 0;
    for (final name in names) {
      if (!_safeName(name) || !seen.add(name)) {
        throw FormatException('Unsafe or duplicate media name', name);
      }
      total += media[name]!.length;
    }
    total += database.length;
    if (total > maxBytes) {
      throw const FormatException('Backup exceeds size limit');
    }
    final manifest = <String, Object>{
      'version': 1,
      'database': _entry('collection.sqlite', database),
      'media': [for (final name in names) _entry(name, media[name]!)],
    };
    final manifestBytes = Uint8List.fromList(utf8.encode(jsonEncode(manifest)));
    final payloadSize = manifestBytes.length + total;
    if (manifestBytes.length > _manifestLimit ||
        _headerSize + payloadSize > maxBytes) {
      throw const FormatException('Backup exceeds size limit');
    }
    final out = BytesBuilder(copy: false)
      ..add(_magic)
      ..add(_u32(manifestBytes.length))
      ..add(_u32(payloadSize))
      ..add(sha256.convert(manifestBytes).bytes)
      ..add(manifestBytes)
      ..add(database);
    for (final name in names) {
      out.add(media[name]!);
    }
    return out.takeBytes();
  }

  static PortableBackup fromCollectionPackage(Uint8List bytes) {
    final contents = decodeApkg(bytes);
    return PortableBackup(contents.collectionDatabase, contents.mediaFiles);
  }

  static bool hasHeader(Uint8List bytes) =>
      bytes.length >= _magic.length &&
      _magic.indexed.every((e) => bytes[e.$1] == e.$2);

  static PortableBackup decode(Uint8List bytes) {
    if (bytes.length < _headerSize || bytes.length > maxBytes) {
      throw const FormatException('Invalid backup size');
    }
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) {
        throw const FormatException('Not a portable backup');
      }
    }
    final data = ByteData.sublistView(bytes);
    final manifestLength = data.getUint32(8, Endian.big);
    final payloadLength = data.getUint32(12, Endian.big);
    if (payloadLength != bytes.length - _headerSize ||
        manifestLength > _manifestLimit ||
        manifestLength > payloadLength) {
      throw const FormatException('Truncated or malformed backup');
    }
    final manifestEnd = _headerSize + manifestLength;
    final raw = Uint8List.sublistView(bytes, _headerSize, manifestEnd);
    if (sha256.convert(raw) != Digest(bytes.sublist(16, _headerSize))) {
      throw const FormatException('Corrupted manifest');
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(raw));
    } on Object {
      throw const FormatException('Invalid backup manifest');
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != 1 ||
        decoded['database'] is! Map<String, dynamic> ||
        decoded['media'] is! List ||
        (decoded['media'] as List).length > 20000) {
      throw const FormatException('Unsupported backup manifest');
    }
    var offset = manifestEnd;
    final db = _readEntry(
      decoded['database'] as Map<String, dynamic>,
      bytes,
      offset,
      expectedName: 'collection.sqlite',
    );
    offset += db.length;
    final media = <String, Uint8List>{};
    for (final item in decoded['media'] as List) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid media entry');
      }
      final name = item['name'];
      if (name is! String || !_safeName(name) || media.containsKey(name)) {
        throw FormatException('Unsafe or duplicate media name', name);
      }
      final content = _readEntry(item, bytes, offset, expectedName: name);
      media[name] = content;
      offset += content.length;
    }
    if (offset != bytes.length) {
      throw const FormatException('Unexpected trailing bytes');
    }
    if (db.isEmpty) throw const FormatException('Empty database');
    return PortableBackup(db, media);
  }

  static Map<String, Object> _entry(String name, Uint8List bytes) => {
    'name': name,
    'length': bytes.length,
    'sha256': sha256.convert(bytes).toString(),
  };

  static Uint8List _readEntry(
    Map<String, dynamic> entry,
    Uint8List bytes,
    int offset, {
    required String expectedName,
  }) {
    if (entry['name'] != expectedName ||
        entry['length'] is! int ||
        entry['sha256'] is! String) {
      throw const FormatException('Invalid backup entry');
    }
    final length = entry['length'] as int;
    if (length < 0 || length > maxBytes || offset + length > bytes.length) {
      throw const FormatException('Truncated backup entry');
    }
    final content = Uint8List.sublistView(bytes, offset, offset + length);
    if (sha256.convert(content).toString() != entry['sha256']) {
      throw FormatException('Backup checksum mismatch', expectedName);
    }
    return content;
  }

  static bool _safeName(String name) {
    try {
      validateAnkiMediaFilename(name);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  static List<int> _u32(int value) => <int>[
    (value >> 24) & 0xff,
    (value >> 16) & 0xff,
    (value >> 8) & 0xff,
    value & 0xff,
  ];
}
