// SPDX-License-Identifier: AGPL-3.0-or-later
// Original code copyright (c) 2026 Tag Spilman, MIT license retained in LICENSE.
// Adapted from pure_zstd 1.1.0 for bounded decoding on Dart VM and JS. See LICENSE.
/// Thrown when a frame is malformed, or uses a feature this decoder omits.
///
/// Every refusal from this package is one of these, so `on ZstdException` is
/// enough to survive untrusted input.
class ZstdException implements Exception {
  /// Creates an exception carrying [message].
  const ZstdException(this.message);

  /// What was wrong with the frame, for a log rather than for matching on.
  final String message;

  @override
  String toString() => 'ZstdException: $message';
}
