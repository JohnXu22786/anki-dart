/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/// The scope of the capacity measurement, not the location of the app.
enum DatabaseCheckCapacitySource { collectionVolume, webOrigin, unknown }

enum DatabaseCheckCapacity { sufficient, insufficient, unknown }

typedef DatabaseCheckVolumeCapacity = ({
  BigInt? collectionBytes,
  BigInt? availableBytes,
  DatabaseCheckCapacitySource source,
});

/// Classifies the space needed by a database check without touching storage.
///
/// Only measurements for the volume holding the captured collection file
/// can establish that the check has enough space. An origin quota estimate
/// from a browser is not a measurement of that volume.
DatabaseCheckCapacity classifyDatabaseCheckCapacity({
  required BigInt? collectionBytes,
  required BigInt? availableBytes,
  required DatabaseCheckCapacitySource source,
}) {
  if (source != DatabaseCheckCapacitySource.collectionVolume ||
      collectionBytes == null ||
      availableBytes == null ||
      collectionBytes.isNegative ||
      availableBytes.isNegative) {
    return DatabaseCheckCapacity.unknown;
  }

  final requiredBytes = collectionBytes * BigInt.two;
  return requiredBytes > availableBytes
      ? DatabaseCheckCapacity.insufficient
      : DatabaseCheckCapacity.sufficient;
}
