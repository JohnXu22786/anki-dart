/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

final _candidateKey = Object();

typedef RestoreCandidate = ({String database, String media});

/// Scope a trial open to its caller, never to other tabs or a later reload.
RestoreCandidate? restoreCandidateFor(String profile) {
  final lookup = Zone.current[_candidateKey] as RestoreCandidate? Function(String)?;
  return lookup?.call(profile);
}

Future<void> openBeforePublishing({
  required String profile,
  required RestoreCandidate candidate,
  required Future<void> Function() reopen,
  required Future<void> Function() publish,
}) async {
  var active = true;
  try {
    await runZoned(reopen, zoneValues: {
      _candidateKey: (String key) => active && key == profile ? candidate : null,
    });
  } finally {
    active = false;
  }
  await publish();
}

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
  try {
    if (!alreadySelected) {
      // A completed write alone does not prove both pointers can be read.
      if (!await restorePointer() || !await isPreviousSelected()) return false;
    }
    await reopenPrevious();
  } on Object {
    return false;
  }
  return true;
}

final class WebSelectedCollectionUnavailable implements Exception {
  const WebSelectedCollectionUnavailable();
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
