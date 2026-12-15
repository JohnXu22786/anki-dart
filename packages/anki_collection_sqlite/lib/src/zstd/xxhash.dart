// SPDX-License-Identifier: AGPL-3.0-or-later
// Original code copyright (c) 2026 Tag Spilman, MIT license retained in LICENSE.
// Adapted from pure_zstd 1.1.0 for bounded decoding on Dart VM and JS. See LICENSE.
/// XXH64, the hash zstd uses for `Content_Checksum`.
///
/// RFC 8878 section 3.1.1 stores the low 32 bits of the XXH64 of the whole
/// decompressed frame content, seeded with zero, little-endian, after the last
/// block. [Xxh64.digest32] is that value.
///
library;

import 'dart:typed_data';
import 'package:fixnum/fixnum.dart';

Int64 _word(ByteData v, int at) => Int64.fromInts(
  v.getUint32(at + 4, Endian.little),
  v.getUint32(at, Endian.little),
);
final _prime1 = Int64.fromInts(0x9E3779B1, 0x85EBCA87);
final _prime2 = Int64.fromInts(0xC2B2AE3D, 0x27D4EB4F);
final _prime3 = Int64.fromInts(0x165667B1, 0x9E3779F9);
final _prime4 = Int64.fromInts(0x85EBCA77, 0xC2B2AE63);
final _prime5 = Int64.fromInts(0x27D4EB2F, 0x165667C5);

/// XXH64 over as many chunks as the caller has.
///
/// A multi-block frame can feed each block to [update] as it is written,
/// rather than hashing the output again once it is whole. Reading [digest]
/// does not end the hash; more may be fed in afterwards.
class Xxh64 {
  Xxh64({int seed = 0}) : _seed = Int64(seed) {
    reset();
  }

  final Int64 _seed;

  /// Whole 32-byte stripes are consumed straight from the caller's bytes.
  /// This holds only the remainder between calls.
  final Uint8List _tail = Uint8List(32);
  late final ByteData _tailView = ByteData.sublistView(_tail);

  int _tailLength = 0;
  int _length = 0;

  Int64 _v1 = Int64.ZERO;
  Int64 _v2 = Int64.ZERO;
  Int64 _v3 = Int64.ZERO;
  Int64 _v4 = Int64.ZERO;

  /// Discards everything fed in so far, back to the seed given to the
  /// constructor.
  void reset() {
    _v1 = _seed + _prime1 + _prime2;
    _v2 = _seed + _prime2;
    _v3 = _seed;
    _v4 = _seed - _prime1;
    _tailLength = 0;
    _length = 0;
  }

  /// Feeds `data[start..end)`, defaulting to all of [data].
  ///
  /// The range form is so a decoder can hand over the part of an output buffer
  /// it just filled without taking a view of it.
  void update(Uint8List data, [int start = 0, int? end]) {
    final stop = RangeError.checkValidRange(start, end, data.length);
    var at = start;
    _length += stop - at;

    if (_tailLength > 0) {
      final take = stop - at < 32 - _tailLength ? stop - at : 32 - _tailLength;
      _tail.setRange(_tailLength, _tailLength + take, data, at);
      _tailLength += take;
      at += take;
      if (_tailLength < 32) {
        return;
      }
      _stripe(_tailView, 0);
      _tailLength = 0;
    }

    final view = ByteData.sublistView(data);
    while (at + 32 <= stop) {
      _stripe(view, at);
      at += 32;
    }

    if (at < stop) {
      _tail.setRange(0, stop - at, data, at);
      _tailLength = stop - at;
    }
  }

  /// The 64-bit hash of everything fed in so far.
  Int64 get digest {
    // Under 32 bytes the accumulators were never touched, so the hash starts
    // from the seed instead of from their merge. _v3 still holds the seed.
    var h = _length >= 32
        ? _merge(
            _merge(
              _merge(
                _merge(
                  _rotl(_v1, 1) +
                      _rotl(_v2, 7) +
                      _rotl(_v3, 12) +
                      _rotl(_v4, 18),
                  _v1,
                ),
                _v2,
              ),
              _v3,
            ),
            _v4,
          )
        : _v3 + _prime5;
    h += _length;

    // The remainder is consumed eight bytes at a time, then four, then one.
    var at = 0;
    while (at + 8 <= _tailLength) {
      h ^= _round(Int64.ZERO, _word(_tailView, at));
      h = _rotl(h, 27) * _prime1 + _prime4;
      at += 8;
    }
    if (at + 4 <= _tailLength) {
      h ^= _prime1 * _tailView.getUint32(at, Endian.little);
      h = _rotl(h, 23) * _prime2 + _prime3;
      at += 4;
    }
    while (at < _tailLength) {
      h ^= _prime5 * _tail[at];
      h = _rotl(h, 11) * _prime1;
      at++;
    }

    h ^= h.shiftRightUnsigned(33);
    h *= _prime2;
    h ^= h.shiftRightUnsigned(29);
    h *= _prime3;
    h ^= h.shiftRightUnsigned(32);
    return h;
  }

  /// The low 32 bits of [digest]: the value zstd stores as
  /// `Content_Checksum`.
  int get digest32 => (digest & 0xFFFFFFFF).toInt();

  void _stripe(ByteData view, int at) {
    _v1 = _round(_v1, _word(view, at));
    _v2 = _round(_v2, _word(view, at + 8));
    _v3 = _round(_v3, _word(view, at + 16));
    _v4 = _round(_v4, _word(view, at + 24));
  }

  static Int64 _round(Int64 accumulator, Int64 input) {
    final v = accumulator + input * _prime2;
    return _rotl(v, 31) * _prime1;
  }

  static Int64 _merge(Int64 h, Int64 accumulator) =>
      (h ^ _round(Int64.ZERO, accumulator)) * _prime1 + _prime4;

  static Int64 _rotl(Int64 v, int bits) =>
      (v << bits) | (v.shiftRightUnsigned(64 - bits));
}
