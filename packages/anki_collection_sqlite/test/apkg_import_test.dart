// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/import_export.pb.dart' as protocol;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart'
    as protocol_enum;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/src/zstd_frame.dart';
import 'package:archive/archive.dart';
import 'package:test/test.dart';

const _sqliteHeader = [
  0x53,
  0x51,
  0x4c,
  0x69,
  0x74,
  0x65,
  0x20,
  0x66,
  0x6f,
  0x72,
  0x6d,
  0x61,
  0x74,
  0x20,
  0x33,
  0,
];

void main() {
  test('bounds repeated protobuf entries before allocating the manifest', () {
    final archive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'meta',
          protocol.PackageMetadata(
            version: protocol_enum.PackageMetadata_Version.VERSION_LATEST,
          ).writeToBuffer(),
        ),
      )
      ..addFile(ArchiveFile.bytes('collection.anki2', [0]))
      ..addFile(
        ArchiveFile.bytes(
          'collection.anki21b',
          encodeZstandardFrame(Uint8List.fromList(_sqliteHeader)),
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          'media',
          encodeZstandardFrame(
            Uint8List.fromList([
              for (var i = 0; i < 2049; i++) ...[10, 2, 16, 0],
            ]),
          ),
        ),
      );
    expect(
      () => decodeApkg(ZipEncoder().encodeBytes(archive)),
      throwsFormatException,
    );
  });

  test("accepts the full decoded media size with frame overhead", () {
    final bytes = ApkgPackageBuilder.build(
      collectionDatabase: Uint8List.fromList(_sqliteHeader),
      compatibilityDatabase: Uint8List(0),
      mediaFiles: {"full.mp3": Uint8List(16 * 1024 * 1024)},
      legacy: false,
    );
    expect(decodeApkg(bytes).mediaFiles["full.mp3"]!.length, 16 * 1024 * 1024);
  });
  test(
    'compressed streaming frame uses bounded output and verifies checksum',
    () {
      final frame = base64Decode(
        'KLUv/QRYdAAAMGFiYzEyMwEA9//JSxFMAAAIYwEA/P85EAJNAAAIMgEA3BMdCAFQdt20',
      );
      expect(ascii.decode(decodeZstdFrame(frame, 300000)), 'abc123' * 50000);
      expect(
        () => decodeZstdFrame(frame, 299999),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            "message",
            contains("size limit"),
          ),
        ),
      );
      frame.last ^= 1;
      expect(() => decodeZstdFrame(frame, 300000), throwsFormatException);
    },
  );
  test('modern media manifest and database round trip', () {
    final media = Uint8List.fromList([1, 2, 3]);
    final bytes = ApkgPackageBuilder.build(
      collectionDatabase: Uint8List.fromList(_sqliteHeader),
      compatibilityDatabase: Uint8List(0),
      mediaFiles: {'sound.ogg': media},
      legacy: false,
    );
    final result = decodeApkg(bytes);
    expect(result.collectionDatabase, _sqliteHeader);
    expect(result.mediaFiles, {'sound.ogg': media});
  });
  test('reads only the legacy collection and retains validated media', () {
    final media = Uint8List.fromList([1, 2, 3]);
    final bytes = ApkgPackageBuilder.build(
      collectionDatabase: Uint8List.fromList(_sqliteHeader),
      // The compatibility dummy is deliberately not a SQLite database.
      compatibilityDatabase: Uint8List.fromList([1, 2, 3]),
      mediaFiles: {'sound.ogg': media},
      legacy: true,
    );

    final result = decodeLegacyApkg(bytes);

    expect(result.collectionDatabase, _sqliteHeader);
    expect(result.mediaFiles, {'sound.ogg': media});
  });

  test('does not inspect the compatibility database payload', () {
    final bytes = ApkgPackageBuilder.build(
      collectionDatabase: Uint8List.fromList(_sqliteHeader),
      compatibilityDatabase: Uint8List.fromList([1, 2, 3]),
      legacy: true,
    );
    _corruptEntryPayload(bytes, 'collection.anki2');
    expect(() => decodeLegacyApkg(bytes), returnsNormally);
  });

  test('rejects package versions outside the supported legacy layout', () {
    final bytes = ApkgPackageBuilder.build(
      collectionDatabase: Uint8List.fromList(_sqliteHeader),
      compatibilityDatabase: Uint8List.fromList(_sqliteHeader),
    );

    expect(() => decodeLegacyApkg(bytes), throwsFormatException);
  });

  test('rejects unknown package version enum values', () {
    final archive = Archive()
      ..addFile(ArchiveFile.bytes('meta', [0x08, 0x02, 0x08, 0x63]))
      ..addFile(ArchiveFile.bytes('collection.anki2', [0]))
      ..addFile(ArchiveFile.bytes('collection.anki21', _sqliteHeader))
      ..addFile(ArchiveFile.string('media', '{}'));
    final bytes = Uint8List.fromList(ZipEncoder().encodeBytes(archive));
    expect(() => decodeLegacyApkg(bytes), throwsFormatException);
  });

  test('rejects invalid media names and missing numbered members', () {
    for (final manifest in [
      {'0': '../outside'},
      {'0': 'sound.ogg'},
    ]) {
      final bytes = _archiveWithManifest(manifest);
      expect(() => decodeLegacyApkg(bytes), throwsFormatException);
    }
  });

  test('rejects duplicate media manifest keys', () {
    final archive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'meta',
          protocol.PackageMetadata(
            version: protocol_enum.PackageMetadata_Version.VERSION_LEGACY_2,
          ).writeToBuffer(),
        ),
      )
      ..addFile(ArchiveFile.bytes('collection.anki2', [0]))
      ..addFile(ArchiveFile.bytes('collection.anki21', _sqliteHeader))
      ..addFile(ArchiveFile.string('media', '{"0":"first","0":"second"}'))
      ..addFile(ArchiveFile.bytes('0', [1]));
    final bytes = Uint8List.fromList(ZipEncoder().encodeBytes(archive));
    expect(() => decodeLegacyApkg(bytes), throwsFormatException);
  });

  test('decodes short DEFLATE matches at distances greater than length', () {
    final payload = Uint8List.fromList([
      ...List<int>.generate(64, (index) => (index * 37 + 11) % 256),
      11,
      48,
      85,
    ]);
    final archive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'meta',
          protocol.PackageMetadata(
            version: protocol_enum.PackageMetadata_Version.VERSION_LEGACY_2,
          ).writeToBuffer(),
        ),
      )
      ..addFile(ArchiveFile.bytes('collection.anki2', [0]))
      ..addFile(ArchiveFile.bytes('collection.anki21', _sqliteHeader))
      ..addFile(ArchiveFile.string('media', '{"0":"sound.bin"}'))
      ..addFile(
        ArchiveFile.bytes('0', payload)..compression = CompressionType.deflate,
      );

    final contents = decodeLegacyApkg(
      Uint8List.fromList(ZipEncoder().encodeBytes(archive)),
    );

    expect(contents.mediaFiles['sound.bin'], payload);
  });

  test('caps actual deflate output when the ZIP size is understated', () {
    final bytes = _archiveWithLargeMedia();
    final data = ByteData.sublistView(bytes);
    var central = -1;
    for (var offset = 0; offset <= bytes.length - 46; offset++) {
      if (data.getUint32(offset, Endian.little) == 0x02014b50) {
        final nameLength = data.getUint16(offset + 28, Endian.little);
        final name = utf8.decode(
          bytes.sublist(offset + 46, offset + 46 + nameLength),
        );
        if (name == '0') {
          central = offset;
          break;
        }
      }
    }
    expect(central, isNonNegative);
    final local = data.getUint32(central + 42, Endian.little);
    data.setUint32(central + 24, 1, Endian.little);
    data.setUint32(local + 22, 1, Endian.little);
    expect(() => decodeLegacyApkg(bytes), throwsFormatException);
  });

  test('rejects an input archive over the byte limit', () {
    expect(
      () => decodeLegacyApkg(Uint8List(maxLocalApkgBytes + 1)),
      throwsFormatException,
    );
  });

  test('rejects malformed protobuf metadata', () {
    final archive = Archive()..addFile(ArchiveFile.bytes('meta', [0]));
    final bytes = Uint8List.fromList(ZipEncoder().encodeBytes(archive));
    expect(() => decodeLegacyApkg(bytes), throwsFormatException);
  });
}

Uint8List _archiveWithManifest(Map<String, String> manifest) {
  final archive = Archive()
    ..addFile(
      ArchiveFile.bytes(
        'meta',
        protocol.PackageMetadata(
          version: protocol_enum.PackageMetadata_Version.VERSION_LEGACY_2,
        ).writeToBuffer(),
      ),
    )
    ..addFile(ArchiveFile.bytes('collection.anki2', [0]))
    ..addFile(ArchiveFile.bytes('collection.anki21', _sqliteHeader))
    ..addFile(ArchiveFile.string('media', jsonEncode(manifest)));
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

Uint8List _archiveWithLargeMedia() {
  final archive = Archive()
    ..addFile(
      ArchiveFile.bytes(
        'meta',
        protocol.PackageMetadata(
          version: protocol_enum.PackageMetadata_Version.VERSION_LEGACY_2,
        ).writeToBuffer(),
      ),
    )
    ..addFile(ArchiveFile.bytes('collection.anki2', [0]))
    ..addFile(ArchiveFile.bytes('collection.anki21', _sqliteHeader))
    ..addFile(ArchiveFile.string('media', '{"0":"sound.ogg"}'))
    ..addFile(
      ArchiveFile.bytes('0', List.filled(65536, 65))
        ..compression = CompressionType.deflate,
    );
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

void _corruptEntryPayload(Uint8List bytes, String target) {
  final data = ByteData.sublistView(bytes);
  for (var offset = 0; offset <= bytes.length - 46; offset++) {
    if (data.getUint32(offset, Endian.little) != 0x02014b50) continue;
    final nameLength = data.getUint16(offset + 28, Endian.little);
    final name = utf8.decode(
      bytes.sublist(offset + 46, offset + 46 + nameLength),
    );
    if (name != target) continue;
    final local = data.getUint32(offset + 42, Endian.little);
    final localNameLength = data.getUint16(local + 26, Endian.little);
    final extraLength = data.getUint16(local + 28, Endian.little);
    bytes[local + 30 + localNameLength + extraLength] ^= 0xff;
    return;
  }
  fail('ZIP entry $target not found');
}
