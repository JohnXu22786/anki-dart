// SPDX-License-Identifier: AGPL-3.0-or-later
// Original code copyright (c) 2026 Tag Spilman, MIT license retained in LICENSE.
// Adapted from pure_zstd 1.1.0 for bounded decoding on Dart VM and JS. See LICENSE.
import 'dart:typed_data';

import 'exception.dart';

/// Reads a zstd entropy bitstream, which runs backwards.
///
/// Every FSE and Huffman stream in a zstd frame is written from its end: the
/// last byte holds the first bits, and within a byte the most significant bit
/// comes first. Read as a little-endian integer the whole stream is one big
/// number consumed from the top down, which is what this does.
///
/// The final byte carries a set bit marking where the data stops; the zeroes
/// above it are padding and the marker itself is not data.
class ReverseBitReader {
  ReverseBitReader();

  Uint8List _bytes = Uint8List(0);

  int _start = 0;
  int _remaining = 0;

  void reset(Uint8List bytes, int start, int end) {
    if (end <= start || bytes[end - 1] == 0)
      throw const ZstdException('missing entropy marker');
    _start = start;
    _bytes = bytes;
    _remaining = (end - start - 1) * 8 + bytes[end - 1].bitLength - 1;
  }

  bool get finished => _remaining == 0;
  bool get exhausted => _remaining < 0;
  void fill() {}
  // Consume at most one byte per iteration to keep JS shifts within 32 bits.
  int peek(int count) {
    var pos = _remaining;
    var value = 0;
    while (count > 0 && pos > 0) {
      final byte = (pos - 1) >> 3;
      final available = pos - byte * 8;
      final take = available < count ? available : count;
      value =
          (value << take) |
          ((_bytes[_start + byte] >> (available - take)) & ((1 << take) - 1));
      count -= take;
      pos -= take;
    }
    return value << count;
  }

  void skip(int count) {
    _remaining -= count;
  }

  int read(int count) {
    final value = peek(count);
    skip(count);
    return value;
  }
}

/// Reads the forward, least-significant-bit-first bitstream that an FSE table
/// description uses. Table descriptions are tiny and read once per block, so
/// this favours being obviously correct over being quick.
class ForwardBitReader {
  ForwardBitReader(this._bytes, this._end, int startByte)
    : _position = startByte * 8;

  final Uint8List _bytes;
  final int _end;
  int _position;

  /// The next 32 bits, unconsumed. Reads past the end come back as zeroes.
  int peek32() {
    final index = _position >> 3;
    var value = 0;
    for (var k = 0; k < 5; k++) {
      final at = index + k;
      if (at < _end) {
        value |= _bytes[at] << (8 * k);
      }
    }
    return value >> (_position & 7);
  }

  void skip(int count) {
    _position += count;
  }

  /// The number of bytes consumed, counting a partial byte as whole.
  int bytesUsed(int startByte) => ((_position + 7) >> 3) - startByte;
}
