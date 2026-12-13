/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

/// Transport to the pinned Anki Core runtime.
abstract interface class CoreBackendTransport {
  /// Runs a protobuf service call on a worker isolate.
  ///
  /// Set [allowConcurrent] for Core progress or abort calls that must be
  /// dispatched while another backend operation is running.
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  });

  Future<Uint8List> runDbCommand(Uint8List jsonRequest);

  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  });

  Future<void> closeCollection();

  Future<void> close();
}

/// Optional transport capability that acknowledges when a queued RPC is
/// actually dispatched, rather than when the runtime merely dequeues it.
abstract interface class CoreBackendTransportWithStartAck {
  Future<Uint8List> runServiceMethodWithStartAck(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    required void Function() onStarted,
    bool allowConcurrent = false,
  });
}

/// Core returned a failed command and its original error payload.
final class CoreBackendException implements Exception {
  const CoreBackendException(this.status, this.bytes);

  final int status;
  final Uint8List bytes;

  @override
  String toString() => 'Anki Core command failed (status $status).';
}

/// Web currently has no executable Anki Core backend for the pinned source.
Future<CoreBackendTransport> createCoreBackendTransport({
  required Uint8List initRequest,
}) => Future.error(
  UnsupportedError(
    'Anki Core is not available on Web; no backend was created.',
  ),
);
