/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:ffi';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

export 'core_backend_transport_stub.dart'
    show
        CoreBackendException,
        CoreBackendTransport,
        CoreBackendTransportWithStartAck;
import 'core_backend_transport_stub.dart'
    show
        CoreBackendException,
        CoreBackendTransport,
        CoreBackendTransportWithStartAck;

typedef _CreateNative = Int32 Function(
  Pointer<Uint8>,
  IntPtr,
  Pointer<Pointer<Void>>,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _CreateDart = int Function(
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Void>>,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _ServiceNative = Int32 Function(
  Pointer<Void>,
  Uint32,
  Uint32,
  Pointer<Uint8>,
  IntPtr,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _ServiceDart = int Function(
  Pointer<Void>,
  int,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _DbNative = Int32 Function(
  Pointer<Void>,
  Pointer<Uint8>,
  IntPtr,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _DbDart = int Function(
  Pointer<Void>,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _OpenCollectionNative = Int32 Function(
  Pointer<Void>,
  Pointer<Uint8>,
  IntPtr,
  Pointer<Uint8>,
  IntPtr,
  Pointer<Uint8>,
  IntPtr,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _OpenCollectionDart = int Function(
  Pointer<Void>,
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _CloseCollectionNative = Int32 Function(
  Pointer<Void>,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _CloseCollectionDart = int Function(
  Pointer<Void>,
  Pointer<Pointer<Uint8>>,
  Pointer<IntPtr>,
);
typedef _FreeBytesNative = Void Function(Pointer<Uint8>, IntPtr);
typedef _FreeBytesDart = void Function(Pointer<Uint8>, int);
typedef _DropNative = Void Function(Pointer<Void>);
typedef _DropDart = void Function(Pointer<Void>);

/// Owns one Anki Core Backend and runs its blocking calls off the caller's
/// isolate. Calls are serialized except explicitly concurrent control calls.
final class NativeCoreBackendTransport
    implements CoreBackendTransport, CoreBackendTransportWithStartAck {
  NativeCoreBackendTransport._(
    this._backendAddress,
    this._libraryName, {
    this._beforeDrop,
  });

  final int _backendAddress;
  final String _libraryName;
  final Future<void> Function()? _beforeDrop;
  Future<void> _tail = Future<void>.value();
  final Set<Future<void>> _concurrentCalls = {};
  bool _closed = false;
  bool _closing = false;
  bool _collectionOpen = false;
  Future<void>? _closeFuture;

  static Future<NativeCoreBackendTransport> open({
    required Uint8List initRequest,
  }) async {
    return _open(initRequest: initRequest);
  }

  /// Opens a real backend while allowing tests to fail the backend-drop step.
  @visibleForTesting
  static Future<NativeCoreBackendTransport> openForTesting({
    required Uint8List initRequest,
    required Future<void> Function() beforeDrop,
  }) => _open(initRequest: initRequest, beforeDrop: beforeDrop);

  static Future<NativeCoreBackendTransport> _open({
    required Uint8List initRequest,
    Future<void> Function()? beforeDrop,
  }) async {
    final libraryName = _libraryNameForPlatform();
    final result = await Isolate.run(
      () => _createBackend(libraryName, Uint8List.fromList(initRequest)),
    );
    final (status, backendAddress, bytes) = result;
    if (status != 0) throw CoreBackendException(status, bytes);
    return NativeCoreBackendTransport._(
      backendAddress,
      libraryName,
      beforeDrop: beforeDrop,
    );
  }

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) => _runServiceMethod(
    serviceId,
    methodId,
    protobufRequest,
    allowConcurrent: allowConcurrent,
  );

  @override
  Future<Uint8List> runServiceMethodWithStartAck(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    required void Function() onStarted,
    bool allowConcurrent = false,
  }) => _runServiceMethod(
    serviceId,
    methodId,
    protobufRequest,
    allowConcurrent: allowConcurrent,
    onStarted: onStarted,
  );

  Future<Uint8List> _runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    required bool allowConcurrent,
    void Function()? onStarted,
  }) {
    final request = Uint8List.fromList(protobufRequest);
    Future<Uint8List> operation() async {
      if (serviceId < 0 || serviceId > 0xffffffff) {
        throw RangeError.range(serviceId, 0, 0xffffffff, 'serviceId');
      }
      if (methodId < 0 || methodId > 0xffffffff) {
        throw RangeError.range(methodId, 0, 0xffffffff, 'methodId');
      }
      final (status, bytes) = await _runServiceMethodInIsolate(
        _libraryName,
        _backendAddress,
        serviceId,
        methodId,
        request,
        onStarted: onStarted,
      );
      if (status != 0) throw CoreBackendException(status, bytes);
      return bytes;
    }

    return allowConcurrent
        ? _runConcurrently(operation)
        : _serialize(operation);
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) {
    final request = Uint8List.fromList(jsonRequest);
    return _serialize(() async {
      final (status, bytes) = await _runDbCommandInIsolate(
        _libraryName,
        _backendAddress,
        request,
      );
      if (status != 0) throw CoreBackendException(status, bytes);
      return bytes;
    });
  }

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => _serialize(() async {
    if (_collectionOpen) {
      throw StateError('Anki Core already has an open collection.');
    }
    final (status, bytes) = await _openCoreCollectionInIsolate(
      _libraryName,
      _backendAddress,
      collectionPath,
      mediaFolderPath,
      mediaDbPath,
    );
    if (status != 0) throw CoreBackendException(status, bytes);
    _collectionOpen = true;
  });

  @override
  Future<void> closeCollection() => _serialize(() async {
    if (!_collectionOpen) return;
    final (status, bytes) = await _closeCoreCollectionInIsolate(
      _libraryName,
      _backendAddress,
    );
    if (status != 0) throw CoreBackendException(status, bytes);
    _collectionOpen = false;
  });

  Future<T> _serialize<T>(Future<T> Function() operation) {
    if (_closed || _closing) {
      return Future<T>.error(StateError('Anki Core backend is closed.'));
    }
    final result = _tail.then((_) {
      if (_closed) throw StateError('Anki Core backend is closed.');
      return operation();
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<T> _runConcurrently<T>(Future<T> Function() operation) {
    if (_closed || _closing) {
      return Future<T>.error(StateError('Anki Core backend is closed.'));
    }
    final result = operation();
    final settled = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _concurrentCalls.add(settled);
    settled.then((_) => _concurrentCalls.remove(settled));
    return result;
  }

  @override
  Future<void> close() {
    final pendingClose = _closeFuture;
    if (pendingClose != null) return pendingClose;
    if (_closed) return Future<void>.value();
    _closing = true;
    final closeFuture = () async {
      try {
        await _tail;
        while (_concurrentCalls.isNotEmpty) {
          await Future.wait(_concurrentCalls.toList());
        }
        await _beforeDrop?.call();
        await _dropBackendInIsolate(_libraryName, _backendAddress);
        _collectionOpen = false;
        _closed = true;
      } catch (_) {
        // A failed drop leaves the native handle owned by this transport.
        // Let the runtime retry closeCollection() and close() safely.
        _closing = false;
        _closeFuture = null;
        rethrow;
      }
    }();
    _tail = closeFuture.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _closeFuture = closeFuture;
    return closeFuture;
  }
}

String _libraryNameForPlatform() {
  final override = Platform.environment['ANKI_CORE_BRIDGE_LIBRARY'];
  if (override != null && override.isNotEmpty) return override;
  if (Platform.isIOS) return '';
  if (Platform.isLinux) {
    final executableDirectory = File(Platform.resolvedExecutable).parent.path;
    final bundledLibrary = File(
      '$executableDirectory${Platform.pathSeparator}lib'
      '${Platform.pathSeparator}libanki_core_bridge.so',
    );
    if (bundledLibrary.existsSync()) return bundledLibrary.path;
    return 'libanki_core_bridge.so';
  }
  if (Platform.isAndroid) return 'libanki_core_bridge.so';
  if (Platform.isMacOS) {
    final executableDirectory = File(Platform.resolvedExecutable).parent.path;
    final bundledLibrary = File(
      '$executableDirectory${Platform.pathSeparator}..'
      '${Platform.pathSeparator}Frameworks${Platform.pathSeparator}'
      'libanki_core_bridge.dylib',
    );
    if (bundledLibrary.existsSync()) return bundledLibrary.path;
    return 'libanki_core_bridge.dylib';
  }
  if (Platform.isWindows) return 'anki_core_bridge.dll';
  throw UnsupportedError('Anki Core host is unsupported on this platform.');
}

DynamicLibrary _openLibrary(String name) =>
    name.isEmpty ? DynamicLibrary.process() : DynamicLibrary.open(name);

(int, int, Uint8List) _createBackend(String name, Uint8List initRequest) {
  final library = _openLibrary(name);
  final create = library.lookupFunction<_CreateNative, _CreateDart>(
    'anki_core_backend_create',
  );
  final freeBytes = library.lookupFunction<_FreeBytesNative, _FreeBytesDart>(
    'anki_core_bytes_free',
  );
  final input = _copyToNative(initRequest);
  final backendOut = calloc<Pointer<Void>>();
  final errorOut = calloc<Pointer<Uint8>>();
  final errorLength = calloc<IntPtr>();
  try {
    final status = create(
      input,
      initRequest.length,
      backendOut,
      errorOut,
      errorLength,
    );
    final bytes = _copyFromNative(errorOut.value, errorLength.value);
    if (errorOut.value != nullptr) freeBytes(errorOut.value, errorLength.value);
    return (status, backendOut.value.address, bytes);
  } finally {
    calloc.free(input);
    calloc.free(backendOut);
    calloc.free(errorOut);
    calloc.free(errorLength);
  }
}

Future<(int, Uint8List)> _runServiceMethodInIsolate(
  String name,
  int backendAddress,
  int serviceId,
  int methodId,
  Uint8List request, {
  void Function()? onStarted,
}) async {
  if (onStarted == null) {
    return Isolate.run(
      () =>
          _runServiceMethod(name, backendAddress, serviceId, methodId, request),
    );
  }
  final startedPort = ReceivePort();
  final result = _runServiceMethodInIsolateWithStartAck(
    name,
    backendAddress,
    serviceId,
    methodId,
    request,
    startedPort.sendPort,
  );
  try {
    await Future.any<void>([
      startedPort.first.then<void>((_) => onStarted()),
      result.then<void>(
        (_) => Completer<void>().future,
        onError: (Object error, StackTrace stackTrace) =>
            Error.throwWithStackTrace(error, stackTrace),
      ),
    ]);
  } finally {
    startedPort.close();
  }
  return result;
}

Future<(int, Uint8List)> _runServiceMethodInIsolateWithStartAck(
  String name,
  int backendAddress,
  int serviceId,
  int methodId,
  Uint8List request,
  SendPort startedSendPort,
) => Isolate.run(
  () => _runServiceMethod(
    name,
    backendAddress,
    serviceId,
    methodId,
    request,
    onStartedPort: startedSendPort,
  ),
);

(int, Uint8List) _runServiceMethod(
  String name,
  int backendAddress,
  int serviceId,
  int methodId,
  Uint8List request, {
  SendPort? onStartedPort,
}) {
  final library = _openLibrary(name);
  final run = library.lookupFunction<_ServiceNative, _ServiceDart>(
    'anki_core_run_service_method',
  );
  return _runBytesCall(library, request, (input, output, length) {
    onStartedPort?.send(null);
    return run(
      Pointer<Void>.fromAddress(backendAddress),
      serviceId,
      methodId,
      input,
      request.length,
      output,
      length,
    );
  });
}

Future<(int, Uint8List)> _runDbCommandInIsolate(
  String name,
  int backendAddress,
  Uint8List request,
) => Isolate.run(() => _runDbCommand(name, backendAddress, request));

(int, Uint8List) _runDbCommand(
  String name,
  int backendAddress,
  Uint8List request,
) {
  final library = _openLibrary(name);
  final run = library.lookupFunction<_DbNative, _DbDart>(
    'anki_core_run_db_command',
  );
  return _runBytesCall(library, request, (input, output, length) {
    return run(
      Pointer<Void>.fromAddress(backendAddress),
      input,
      request.length,
      output,
      length,
    );
  });
}

(int, Uint8List) _runBytesCall(
  DynamicLibrary library,
  Uint8List request,
  int Function(Pointer<Uint8>, Pointer<Pointer<Uint8>>, Pointer<IntPtr>) call,
) {
  final freeBytes = library.lookupFunction<_FreeBytesNative, _FreeBytesDart>(
    'anki_core_bytes_free',
  );
  final input = _copyToNative(request);
  final output = calloc<Pointer<Uint8>>();
  final outputLength = calloc<IntPtr>();
  try {
    final status = call(input, output, outputLength);
    final bytes = _copyFromNative(output.value, outputLength.value);
    if (output.value != nullptr) freeBytes(output.value, outputLength.value);
    return (status, bytes);
  } finally {
    calloc.free(input);
    calloc.free(output);
    calloc.free(outputLength);
  }
}

Future<(int, Uint8List)> _openCoreCollectionInIsolate(
  String name,
  int backendAddress,
  String collectionPath,
  String mediaFolderPath,
  String mediaDbPath,
) => Isolate.run(
  () => _openCoreCollection(
    name,
    backendAddress,
    collectionPath,
    mediaFolderPath,
    mediaDbPath,
  ),
);

(int, Uint8List) _openCoreCollection(
  String name,
  int backendAddress,
  String collectionPath,
  String mediaFolderPath,
  String mediaDbPath,
) {
  final library = _openLibrary(name);
  final open = library
      .lookupFunction<_OpenCollectionNative, _OpenCollectionDart>(
        'anki_core_backend_open_collection',
      );
  final freeBytes = library.lookupFunction<_FreeBytesNative, _FreeBytesDart>(
    'anki_core_bytes_free',
  );
  final collectionBytes = utf8.encode(collectionPath);
  final mediaBytes = utf8.encode(mediaFolderPath);
  final mediaDbBytes = utf8.encode(mediaDbPath);
  final collection = _copyToNative(Uint8List.fromList(collectionBytes));
  final media = _copyToNative(Uint8List.fromList(mediaBytes));
  final mediaDb = _copyToNative(Uint8List.fromList(mediaDbBytes));
  final output = calloc<Pointer<Uint8>>();
  final outputLength = calloc<IntPtr>();
  try {
    final status = open(
      Pointer<Void>.fromAddress(backendAddress),
      collection,
      collectionBytes.length,
      media,
      mediaBytes.length,
      mediaDb,
      mediaDbBytes.length,
      output,
      outputLength,
    );
    final bytes = _copyFromNative(output.value, outputLength.value);
    if (output.value != nullptr) freeBytes(output.value, outputLength.value);
    return (status, bytes);
  } finally {
    calloc.free(collection);
    calloc.free(media);
    calloc.free(mediaDb);
    calloc.free(output);
    calloc.free(outputLength);
  }
}

Future<(int, Uint8List)> _closeCoreCollectionInIsolate(
  String name,
  int backendAddress,
) => Isolate.run(() => _closeCoreCollection(name, backendAddress));

(int, Uint8List) _closeCoreCollection(String name, int backendAddress) {
  final library = _openLibrary(name);
  final close = library
      .lookupFunction<_CloseCollectionNative, _CloseCollectionDart>(
        'anki_core_backend_close_collection',
      );
  final freeBytes = library.lookupFunction<_FreeBytesNative, _FreeBytesDart>(
    'anki_core_bytes_free',
  );
  final output = calloc<Pointer<Uint8>>();
  final outputLength = calloc<IntPtr>();
  try {
    final status = close(
      Pointer<Void>.fromAddress(backendAddress),
      output,
      outputLength,
    );
    final bytes = _copyFromNative(output.value, outputLength.value);
    if (output.value != nullptr) freeBytes(output.value, outputLength.value);
    return (status, bytes);
  } finally {
    calloc.free(output);
    calloc.free(outputLength);
  }
}

void _dropBackend(String name, int backendAddress) {
  final drop = _openLibrary(name)
      .lookupFunction<_DropNative, _DropDart>('anki_core_backend_drop');
  drop(Pointer<Void>.fromAddress(backendAddress));
}

Future<void> _dropBackendInIsolate(String name, int backendAddress) =>
    Isolate.run(() => _dropBackend(name, backendAddress));

Future<CoreBackendTransport> createCoreBackendTransport({
  required Uint8List initRequest,
}) => NativeCoreBackendTransport.open(initRequest: initRequest);

Pointer<Uint8> _copyToNative(Uint8List bytes) {
  final pointer = calloc<Uint8>(bytes.isEmpty ? 1 : bytes.length);
  pointer.asTypedList(bytes.length).setAll(0, bytes);
  return pointer;
}

Uint8List _copyFromNative(Pointer<Uint8> bytes, int length) =>
    bytes == nullptr || length == 0
    ? Uint8List(0)
    : Uint8List.fromList(bytes.asTypedList(length));
