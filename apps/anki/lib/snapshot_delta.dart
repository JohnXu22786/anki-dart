/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Bounded binary prefix/suffix delta for complete snapshot byte strings.
/// The caller must authenticate the base with its strong ETag before apply.
abstract final class SnapshotDelta {
  static const header = 'Anki-Snapshot-Delta';
  static const protocol = 'adl1';
  static const mime = 'application/vnd.anki.snapshot-delta-v1';
  static const _magic = [0x41, 0x44, 0x4c, 0x31]; // ADL1
  static const _headerSize = 16;

  static Uint8List encode(Uint8List base, Uint8List target) {
    var prefix = 0;
    final common = base.length < target.length ? base.length : target.length;
    while (prefix < common && base[prefix] == target[prefix]) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < common - prefix &&
        base[base.length - suffix - 1] == target[target.length - suffix - 1]) {
      suffix++;
    }
    final changed = target.length - prefix - suffix;
    final out = Uint8List(_headerSize + changed);
    out.setRange(0, 4, _magic);
    final view = ByteData.sublistView(out);
    view.setUint32(4, base.length, Endian.big);
    view.setUint32(8, prefix, Endian.big);
    view.setUint32(12, suffix, Endian.big);
    out.setRange(_headerSize, out.length, target, prefix);
    return out;
  }

  static Uint8List apply(
    Uint8List base,
    Uint8List delta, {
    required int maxBytes,
  }) {
    if (delta.length < _headerSize ||
        !_magic.asMap().entries.every((e) => delta[e.key] == e.value)) {
      throw const FormatException('Invalid snapshot delta');
    }
    final view = ByteData.sublistView(delta);
    final baseLength = view.getUint32(4, Endian.big);
    final prefix = view.getUint32(8, Endian.big);
    final suffix = view.getUint32(12, Endian.big);
    if (baseLength != base.length ||
        prefix > base.length ||
        suffix > base.length - prefix ||
        delta.length - _headerSize > maxBytes ||
        prefix + suffix + delta.length - _headerSize > maxBytes) {
      throw const FormatException('Invalid snapshot delta bounds');
    }
    final result = Uint8List(prefix + delta.length - _headerSize + suffix);
    result.setRange(0, prefix, base);
    result.setRange(
      prefix,
      prefix + delta.length - _headerSize,
      delta,
      _headerSize,
    );
    result.setRange(
      result.length - suffix,
      result.length,
      base,
      base.length - suffix,
    );
    return result;
  }
}

/// One in-memory baseline. Never persist the token or a new browser copy.
/// A cache miss always uses the original conditional full upload.
final class SnapshotBaseline {
  Uint8List? _bytes;
  String? _identity;
  String? _version;

  void remember(String token, String version, Uint8List bytes) {
    _identity = sha256.convert(token.codeUnits).toString();
    _version = version;
    _bytes = bytes;
  }

  Uint8List? take(String token, String? version) {
    final matches =
        _identity == sha256.convert(token.codeUnits).toString() &&
        _version == version;
    final bytes = _bytes;
    _bytes = null;
    _identity = null;
    _version = null;
    return matches ? bytes : null;
  }

  Future<void> upload(
    String token,
    Uint8List bytes,
    String? version,
    String? capability,
    Future<String> Function(Uint8List payload, bool delta) send,
  ) async {
    final negotiated = capability == SnapshotDelta.protocol;
    final base = take(token, version);
    final delta = negotiated && base != null
        ? SnapshotDelta.encode(base, bytes)
        : null;
    final useDelta = delta != null && delta.length < bytes.length;
    final ack = await send(useDelta ? delta : bytes, useDelta);
    if (ack != '"${sha256.convert(bytes)}"') {
      throw const FormatException('Snapshot acknowledgement mismatch');
    }
    if (negotiated) remember(token, ack, bytes);
  }
}
