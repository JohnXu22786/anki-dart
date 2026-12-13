/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/// Restores the prior active collection pointer before reopening that profile.
///
/// A false result means the old collection was not safely selected and opened.
Future<bool> restorePreviousWebCollectionGeneration({
  required Future<bool> Function() isPreviousSelected,
  required Future<bool> Function() restorePointer,
  required Future<void> Function() reopenPrevious,
}) async {
  var alreadySelected = false;
  try {
    alreadySelected = await isPreviousSelected();
  } on Object {
    // Fall back to explicitly restoring the pointer when it cannot be read.
  }
  if (!alreadySelected && !await restorePointer()) return false;
  try {
    await reopenPrevious();
  } on Object {
    return false;
  }
  return true;
}

String webProfileLockSupportMessage({
  required bool isSecureContext,
  required bool hasLockManager,
}) {
  if (!isSecureContext) {
    return 'Anki Web needs a secure browser origin (HTTPS or localhost) to '
        'safely open browser-local collection data. Browser storage is scoped '
        'to the exact scheme, host, and port, so opening this app at a '
        'different URL will not move your collection. Keep this origin’s site '
        'data intact until you have a migration plan; your collection remains '
        'stored in this browser profile.';
  }
  if (!hasLockManager) {
    return 'This browser does not support the tab locks Anki Web needs to '
        'protect browser-local collection data. Use a current browser on the '
        'same secure origin. Browser storage is scoped to the exact scheme, '
        'host, and port; keep this origin’s site data intact until you have a '
        'migration plan. Your collection remains stored in this browser '
        'profile.';
  }
  throw ArgumentError('A supported secure browser context has no error');
}

final class WebProfileLockSupportError implements Exception {
  const WebProfileLockSupportError(this.message);

  final String message;

  @override
  String toString() => message;
}
