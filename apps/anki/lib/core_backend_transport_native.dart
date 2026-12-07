/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:ffi';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

export 'core_backend_transport_stub.dart'
    show CoreBackendException, CoreBackendTransport;
import 'core_backend_transport_stub.dart'
    show CoreBackendException, CoreBackendTransport;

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

/// Owns one Anki Core Backend and serializes access to its collection.
final class NativeCoreBackendTransport implements CoreBackendTransport {
  NativeCoreBackendTransport._(
    this._backend,
    this._runService,
    this._runDb,
    this._openCollection,
    this._closeCollection,
    this._freeBytes,
    this._drop,
  );

  final Pointer<Void> _backend;
  final _ServiceDart _runService;
  final _DbDart _runDb;
  final _OpenCollectionDart _openCollection;
  final _CloseCollectionDart _closeCollection;
  final _FreeBytesDart _freeBytes;
  final _DropDart _drop;
  Future<void> _tail = Future<void>.value();
  bool _closed = false;
  bool _closing = false;
  bool _collectionOpen = false;
  Future<void>? _closeFuture;

  static Future<NativeCoreBackendTransport> open({
    required Uint8List initRequest,
  }) async {
    final library = _openLibrary();
    final create = library.lookupFunction<_CreateNative, _CreateDart>(
      'anki_core_backend_create',
    );
    final runService = library.lookupFunction<_ServiceNative, _ServiceDart>(
      'anki_core_run_service_method',
    );
    final runDb = library.lookupFunction<_DbNative, _DbDart>(
      'anki_core_run_db_command',
    );
    final openCollection = library
        .lookupFunction<_OpenCollectionNative, _OpenCollectionDart>(
          'anki_core_backend_open_collection',
        );
    final closeCollection = library
        .lookupFunction<_CloseCollectionNative, _CloseCollectionDart>(
          'anki_core_backend_close_collection',
        );
    final freeBytes = library.lookupFunction<_FreeBytesNative, _FreeBytesDart>(
      'anki_core_bytes_free',
    );
    final drop = library.lookupFunction<_DropNative, _DropDart>(
      'anki_core_backend_drop',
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
      if (status != 0) {
        final bytes = _copyFromNative(errorOut.value, errorLength.value);
        if (errorOut.value != nullptr) {
          freeBytes(errorOut.value, errorLength.value);
        }
        throw CoreBackendException(status, bytes);
      }
      return NativeCoreBackendTransport._(
        backendOut.value,
        runService,
        runDb,
        openCollection,
        closeCollection,
        freeBytes,
        drop,
      );
    } finally {
      calloc.free(input);
      calloc.free(backendOut);
      calloc.free(errorOut);
      calloc.free(errorLength);
    }
  }

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest,
  ) {
    final request = Uint8List.fromList(protobufRequest);
    return _serialize(
      () => _invoke(request, (input, out, length) {
        if (serviceId < 0 || serviceId > 0xffffffff) {
          throw RangeError.range(serviceId, 0, 0xffffffff, 'serviceId');
        }
        if (methodId < 0 || methodId > 0xffffffff) {
          throw RangeError.range(methodId, 0, 0xffffffff, 'methodId');
        }
        return _runService(
          _backend,
          serviceId,
          methodId,
          input,
          request.length,
          out,
          length,
        );
      }),
    );
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) {
    final request = Uint8List.fromList(jsonRequest);
    return _serialize(
      () => _invoke(request, (input, out, length) {
        return _runDb(_backend, input, request.length, out, length);
      }),
    );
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
    final collectionBytes = utf8.encode(collectionPath);
    final mediaBytes = utf8.encode(mediaFolderPath);
    final mediaDbBytes = utf8.encode(mediaDbPath);
    final collection = _copyToNative(Uint8List.fromList(collectionBytes));
    final media = _copyToNative(Uint8List.fromList(mediaBytes));
    final mediaDb = _copyToNative(Uint8List.fromList(mediaDbBytes));
    final output = calloc<Pointer<Uint8>>();
    final outputLength = calloc<IntPtr>();
    try {
      final status = _openCollection(
        _backend,
        collection,
        collectionBytes.length,
        media,
        mediaBytes.length,
        mediaDb,
        mediaDbBytes.length,
        output,
        outputLength,
      );
      final error = _copyFromNative(output.value, outputLength.value);
      if (status != 0) throw CoreBackendException(status, error);
      _collectionOpen = true;
    } finally {
      if (output.value != nullptr) _freeBytes(output.value, outputLength.value);
      calloc.free(collection);
      calloc.free(media);
      calloc.free(mediaDb);
      calloc.free(output);
      calloc.free(outputLength);
    }
  });

  @override
  Future<void> closeCollection() => _serialize(() async {
    if (!_collectionOpen) return;
    final output = calloc<Pointer<Uint8>>();
    final outputLength = calloc<IntPtr>();
    try {
      final status = _closeCollection(_backend, output, outputLength);
      final error = _copyFromNative(output.value, outputLength.value);
      if (status != 0) throw CoreBackendException(status, error);
      _collectionOpen = false;
    } finally {
      if (output.value != nullptr) _freeBytes(output.value, outputLength.value);
      calloc.free(output);
      calloc.free(outputLength);
    }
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

  Future<Uint8List> _invoke(
    Uint8List request,
    int Function(Pointer<Uint8>, Pointer<Pointer<Uint8>>, Pointer<IntPtr>) call,
  ) async {
    final input = _copyToNative(request);
    final output = calloc<Pointer<Uint8>>();
    final outputLength = calloc<IntPtr>();
    try {
      final status = call(input, output, outputLength);
      final bytes = _copyFromNative(output.value, outputLength.value);
      if (status != 0) throw CoreBackendException(status, bytes);
      return bytes;
    } finally {
      if (output.value != nullptr) _freeBytes(output.value, outputLength.value);
      calloc.free(input);
      calloc.free(output);
      calloc.free(outputLength);
    }
  }

  @override
  Future<void> close() {
    final pendingClose = _closeFuture;
    if (pendingClose != null) return pendingClose;
    if (_closed) return Future<void>.value();
    _closing = true;
    final closeFuture = _tail.then((_) {
      _drop(_backend);
      _collectionOpen = false;
      _closed = true;
    });
    _tail = closeFuture.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _closeFuture = closeFuture;
    return closeFuture;
  }
}

Future<CoreBackendTransport> createCoreBackendTransport({
  required Uint8List initRequest,
}) => NativeCoreBackendTransport.open(initRequest: initRequest);

DynamicLibrary _openLibrary() {
  final override = Platform.environment['ANKI_CORE_BRIDGE_LIBRARY'];
  if (override != null && override.isNotEmpty) {
    return DynamicLibrary.open(override);
  }
  if (Platform.isIOS) return DynamicLibrary.process();
  if (Platform.isAndroid) return DynamicLibrary.open('libanki_core_bridge.so');
  if (Platform.isMacOS) return DynamicLibrary.open('libanki_core_bridge.dylib');
  if (Platform.isWindows) return DynamicLibrary.open('anki_core_bridge.dll');
  if (Platform.isLinux) return DynamicLibrary.open('libanki_core_bridge.so');
  throw UnsupportedError('Anki Core host is unsupported on this platform.');
}

Pointer<Uint8> _copyToNative(Uint8List bytes) {
  final pointer = calloc<Uint8>(bytes.isEmpty ? 1 : bytes.length);
  pointer.asTypedList(bytes.length).setAll(0, bytes);
  return pointer;
}

Uint8List _copyFromNative(Pointer<Uint8> bytes, int length) =>
    bytes == nullptr || length == 0
    ? Uint8List(0)
    : Uint8List.fromList(bytes.asTypedList(length));
