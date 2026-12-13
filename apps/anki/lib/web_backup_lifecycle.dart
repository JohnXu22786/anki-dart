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

enum WebProfileLockSupportIssue { insecureOrigin, locksUnavailable }

WebProfileLockSupportIssue? webProfileLockSupportIssue({
  required bool isSecureContext,
  required bool hasLockManager,
}) {
  if (!isSecureContext) return WebProfileLockSupportIssue.insecureOrigin;
  if (!hasLockManager) return WebProfileLockSupportIssue.locksUnavailable;
  return null;
}

final class WebProfileLockSupportError implements Exception {
  const WebProfileLockSupportError(this.issue);

  final WebProfileLockSupportIssue issue;
}

final class WebProfileAlreadyOpenError implements Exception {
  const WebProfileAlreadyOpenError();

  @override
  String toString() => 'The browser profile is already open in another tab.';
}
