// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';
import 'dart:typed_data';

part 'core_unicode16_quick_check_data.dart';

/// A conservative proof that the pinned Core's Unicode 16.0.0 NFC check
/// leaves this string untouched. NFC_QC=Maybe is not proof: reject it without
/// attempting normalization. This deliberately rejects some valid NFC text.
///
/// Never changes the input. This is not a general Unicode normalizer.
bool isProvablyNfcUnicode16(String value) =>
    _fieldProof(value, normalizeText: true, forbidControls: false);

/// True only if the pinned Core's field cleanup is proven not to change this
/// string. Always rejects malformed UTF-16 and ASCII controls except LF/TAB.
bool isCoreNoteFieldUnchanged(String value, {required bool normalizeText}) =>
    _fieldProof(value, normalizeText: normalizeText, forbidControls: true);

/// A strict UTF-8 entry point for bytes independently read from old storage.
/// Never substitutes U+FFFD for malformed input, even when NFC is disabled.
bool areCoreNoteFieldBytesUnchanged(
  Uint8List bytes, {
  required bool normalizeText,
}) {
  try {
    var text = utf8.decode(bytes, allowMalformed: false);
    // Dart's decoder discards a leading UTF-8 BOM; Core treats it as a
    // literal U+FEFF in a field. Restore only that decoded scalar, and verify
    // that the original byte sequence round-trips exactly.
    if (bytes.length >= 3 &&
        bytes[0] == 0xef &&
        bytes[1] == 0xbb &&
        bytes[2] == 0xbf) {
      text = '\ufeff$text';
    }
    final encoded = utf8.encode(text);
    if (encoded.length != bytes.length) return false;
    for (var i = 0; i < bytes.length; i++) {
      if (encoded[i] != bytes[i]) return false;
    }
    return isCoreNoteFieldUnchanged(text, normalizeText: normalizeText);
  } on FormatException {
    return false;
  }
}

bool _fieldProof(
  String value, {
  required bool normalizeText,
  required bool forbidControls,
}) {
  var previousClass = 0;
  // String.runes silently replaces unpaired surrogates. Inspect code units.
  for (var i = 0; i < value.length; i++) {
    var cp = value.codeUnitAt(i);
    if (cp >= 0xd800 && cp <= 0xdbff) {
      if (++i >= value.length) return false;
      final low = value.codeUnitAt(i);
      if (low < 0xdc00 || low > 0xdfff) return false;
      cp = 0x10000 + ((cp - 0xd800) << 10) + (low - 0xdc00);
    } else if (cp >= 0xdc00 && cp <= 0xdfff) {
      return false;
    }
    if (forbidControls &&
        (cp < 0x20 || cp == 0x7f) &&
        cp != 0x09 &&
        cp != 0x0a) {
      return false;
    }
    if (!normalizeText) continue;
    if (cp <= 0x7f) {
      previousClass = 0;
      continue;
    }
    if (_containingRange(_unsafeNfcRanges, 2, cp) >= 0) return false;
    final index = _containingRange(_combiningClassRanges, 3, cp);
    // Unicode 16.0.0 assigns CCC=0 and NFC_QC=Yes by default.
    final currentClass = index < 0 ? 0 : _combiningClassRanges[index + 2];
    if (currentClass != 0 && currentClass < previousClass) return false;
    previousClass = currentClass;
  }
  return true;
}

/// Lists are disjoint, sorted, inclusive ranges verified by the generator.
/// Return the element offset, not the range ordinal.
int _containingRange(List<int> table, int stride, int cp) {
  var lo = 0;
  var hi = table.length ~/ stride;
  while (lo < hi) {
    final mid = lo + (hi - lo) ~/ 2;
    final offset = mid * stride;
    if (cp < table[offset]) {
      hi = mid;
    } else if (cp > table[offset + 1]) {
      lo = mid + 1;
    } else {
      return offset;
    }
  }
  return -1;
}
