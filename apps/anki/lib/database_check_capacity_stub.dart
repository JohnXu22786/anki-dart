/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'collection_runtime.dart';

/// Other targets do not use the Android collection-volume transport.
Future<({int collectionBytes, int availableBytes})?>
readAndroidCollectionVolumeCapacity(CollectionRuntime runtime) async => null;
