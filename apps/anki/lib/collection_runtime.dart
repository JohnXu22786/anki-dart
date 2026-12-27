/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

// The public callback names intentionally differ from their private fields.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    show CompareAnswerRequest;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_dart/anki_dart.dart' show typeAnswerContentForCloze;

import 'core_backend_transport.dart';
import 'collection_runtime_platform_stub.dart'
    if (dart.library.io) 'collection_runtime_platform_native.dart'
    if (dart.library.js_interop) 'collection_runtime_platform_web.dart'
    as platform;

// Core dispatches backend service IDs. BackendCardRenderingService is 27;
// CompareAnswer is delegated after its 3 backend-owned methods, so its ID is 15.
const _backendCardRenderingServiceId = 27;
const _compareAnswerMethodId = 15;

final class _CoreOperationTicket {
  final started = Completer<void>();
  final finished = Completer<void>();
}

/// Permission to reopen only the just-imported collection.
final class CommittedCollectionReopen {
  CommittedCollectionReopen._(this._runtime, this._profile, this._lifecycle);

  final CollectionRuntime _runtime;
  final ProfileId _profile;
  final Object _lifecycle;
  bool _opening = false;
  bool _reopened = false;
  bool _reopenFailed = false;

  bool get isPending => _runtime._isPendingCommittedReopen(this);
  bool get isOpening => _opening;
  bool get hasReopenFailure => _reopenFailed;
  bool get reopenedCurrentOwner =>
      _reopened && identical(_runtime._collectionLifecycle, _lifecycle);

  Future<bool> reopen({
    required bool Function() stillCurrent,
    void Function()? invalidateUndo,
  }) => _runtime._reopenCommitted(this, stillCurrent, invalidateUndo);
}

final class CollectionImportCommittedReopenException implements Exception {
  const CollectionImportCommittedReopenException(this.recovery);

  final CommittedCollectionReopen? recovery;
}

/// Owns the open collection connection for the currently selected profile.
///
/// Profile paths derive from immutable IDs, so renaming a profile does not
/// move or replace its existing collection. Profile selection and connection
/// lifecycle remain serialized through this runtime.
final class CollectionRuntime {
  // Spell out public API names separately from the private implementation
  // fields, so call sites can see the accepted parameter names directly.
  CollectionRuntime({
    required Future<String> Function(ProfileId) locationForProfile,
    Future<CollectionSqliteDriver> Function()? createDriver,
    Future<CollectionSqliteDriver> Function(ProfileId)? createDriverForProfile,
    Future<CoreBackendTransport> Function(ProfileId)? createCoreBackend,
    Future<void> Function(ProfileId, CoreBackendTransport, String)?
    openCoreCollectionForProfile,
    this.coreOwnsCollection = false,
    CollectionOptionsForProfile? optionsForProfile,
    Future<String> Function(String collectionLocation)?
    ensureCoreBackupDirectory,
    Future<List<({String path, int size, DateTime modified})>> Function(
      String collectionLocation,
    )?
    listCoreBackupFiles,
  }) : assert(
         coreOwnsCollection
             ? createCoreBackend != null && openCoreCollectionForProfile != null
             : createDriver != null || createDriverForProfile != null,
       ),
       assert(createDriver == null || createDriverForProfile == null),
       _locationForProfile = locationForProfile,
       _createDriver = coreOwnsCollection
           ? null
           : createDriverForProfile ?? ((_) => createDriver!()),
       _createCoreBackend = createCoreBackend,
       _openCoreCollectionForProfile = openCoreCollectionForProfile,
       _backupDestination = ensureCoreBackupDirectory == null
           ? ((location, force) =>
                 platform.ensureCoreBackupDirectory(location, force: force))
           : ((location, _) => ensureCoreBackupDirectory(location)),
       _ensureCoreBackupDirectory =
           ensureCoreBackupDirectory ?? platform.ensureCoreBackupDirectory,
       _listCoreBackupFiles =
           listCoreBackupFiles ?? platform.listCoreBackupFiles,
       _optionsForProfile = optionsForProfile ?? _defaultOptions;

  final Future<String> Function(ProfileId) _locationForProfile;
  final Future<CollectionSqliteDriver> Function(ProfileId)? _createDriver;
  final Future<CoreBackendTransport> Function(ProfileId)? _createCoreBackend;
  final Future<void> Function(ProfileId, CoreBackendTransport, String)?
  _openCoreCollectionForProfile;
  final Future<String> Function(String collectionLocation)
  _ensureCoreBackupDirectory;
  final Future<List<({String path, int size, DateTime modified})>> Function(
    String collectionLocation,
  )
  _listCoreBackupFiles;
  final CollectionOptionsForProfile _optionsForProfile;

  /// Whether the pinned Core backend, rather than a Dart SQLite connection,
  /// owns the active profile's collection.
  final bool coreOwnsCollection;
  ProfileId? _selectedProfile;
  ProfileId? _openProfile;
  CollectionSqliteStorage? _storage;
  CoreBackendTransport? _coreBackend;
  bool _initialized = false;
  Object _collectionLifecycle = Object();
  Object _coreAdvisoryEpoch = Object();
  final Set<Object> _pendingCoreAdvisoryTransitions = {};
  final _coreAdvisoryChanges = StreamController<Object>.broadcast();
  Object _sqliteViewEpoch = Object();
  Object? _pendingSqliteViewTransition;
  final _sqliteViewChanges = StreamController<Object>.broadcast();
  CommittedCollectionReopen? _pendingCommittedReopen;
  final _committedReopenChanges =
      StreamController<CommittedCollectionReopen>.broadcast();

  Stream<CommittedCollectionReopen> get committedReopenChanges =>
      _committedReopenChanges.stream;

  bool ownsPendingCommittedReopen(CommittedCollectionReopen recovery) =>
      _isPendingCommittedReopen(recovery);

  Object? _discardCommittedReopen() {
    final recovery = _pendingCommittedReopen;
    _collectionLifecycle = Object();
    final sqliteTransition = !coreOwnsCollection && _storage != null
        ? _beginSqliteViewTransition()
        : null;
    _pendingCommittedReopen = null;
    if (recovery != null) _committedReopenChanges.add(recovery);
    return sqliteTransition;
  }

  bool _closeNeedsRetry = false;
  bool _coreCallsAccepted = false;
  bool _coreCollectionAvailable = false;
  bool _coreCollectionWasConsumed = false;
  final Set<Future<void>> _activeCoreCalls = {};
  Future<void> _coreOperationQueue = Future<void>.value();
  bool _exclusiveCoreOperationActive = false;
  Completer<void>? _exclusiveCoreOperationCompleted;
  final Set<Future<void>> _activeConcurrentCoreCalls = {};
  final Map<String, List<_CoreOperationTicket>> _coreOperationStarts = {};
  Future<void> _operationQueue = Future<void>.value();

  /// The open SQLite adapter, for collection repositories and services.
  CollectionSqliteStorage? get storage => _storage;

  /// Invalidated synchronously when common collection lifecycle changes are
  /// requested. A captured operation must also check storage identity.
  Object get pendingCollectionLifecycle => _collectionLifecycle;

  /// Read-only readiness for a captured Core view. This is not an RPC lease.
  /// A requested lifecycle transition invalidates it before the handle closes.
  bool get coreReadOnlyViewReady =>
      coreOwnsCollection &&
      _coreBackend != null &&
      _openProfile != null &&
      _initialized &&
      !_closeNeedsRetry &&
      _coreCallsAccepted &&
      _coreCollectionAvailable;

  /// A read-only advisory view is invalidated when a Core collection may be
  /// replaced, even if the backend and profile identities do not change.
  /// This is neither an RPC lease nor a mutation/recovery receipt.
  Object get coreAdvisoryEpoch => _coreAdvisoryEpoch;
  Stream<Object> get coreAdvisoryChanges => _coreAdvisoryChanges.stream;
  bool get coreAdvisoryReady =>
      coreReadOnlyViewReady && _pendingCoreAdvisoryTransitions.isEmpty;

  void _invalidateCoreAdvisory() {
    if (!coreOwnsCollection) return;
    _coreAdvisoryEpoch = Object();
    _coreAdvisoryChanges.add(_coreAdvisoryEpoch);
  }

  /// Brackets a possible handle replacement from request admission until its
  /// completion. Overlapping requests retain independent pending tokens. This
  /// does not change the existing Core call or lifecycle queues.
  Future<T> withCoreAdvisoryTransition<T>(Future<T> Function() operation) {
    if (!coreOwnsCollection) return operation();
    final token = Object();
    _pendingCoreAdvisoryTransitions.add(token);
    _invalidateCoreAdvisory();
    return () async {
      try {
        return await operation();
      } finally {
        _pendingCoreAdvisoryTransitions.remove(token);
        _invalidateCoreAdvisory();
      }
    }();
  }

  /// Epoch and notifications for SQLite-only read-only Deck Picker history.
  Object get sqliteViewEpoch => _sqliteViewEpoch;
  Stream<Object> get sqliteViewChanges => _sqliteViewChanges.stream;
  bool get sqliteViewTransitionPending => _pendingSqliteViewTransition != null;
  bool get sqliteViewReady =>
      !coreOwnsCollection &&
      _storage != null &&
      _initialized &&
      !_closeNeedsRetry;

  Object? _beginSqliteViewTransition({bool reusePending = false}) {
    if (coreOwnsCollection) return null;
    if (reusePending && _pendingSqliteViewTransition != null) return null;
    final token = Object();
    _pendingSqliteViewTransition = token;
    _sqliteViewEpoch = token;
    _sqliteViewChanges.add(token);
    return token;
  }

  void _finishSqliteViewTransition(Object? token) {
    if (token == null || !identical(_pendingSqliteViewTransition, token)) {
      return;
    }
    _pendingSqliteViewTransition = null;
    if (sqliteViewReady) {
      // A completed replacement is a new readable view, never a resurrection
      // of a lease captured before its initialization boundary.
      _sqliteViewEpoch = Object();
    }
    _sqliteViewChanges.add(_sqliteViewEpoch);
  }

  Future<T> _finishSqliteViewTransitionAfter<T>(
    Object? token,
    Future<T> operation,
  ) async {
    try {
      return await operation;
    } finally {
      _finishSqliteViewTransition(token);
    }
  }

  /// Explains why SQLite-backed app repositories cannot use the collection.
  String get sqliteStorageUnavailableMessage => coreOwnsCollection
      ? 'Anki Core owns this collection; this SQLite-backed service is not connected to Core yet.'
      : 'The active profile collection is not open.';

  /// The active profile's pinned Anki Core transport, when configured.
  CoreBackendTransport? get coreBackend => _coreBackend;

  /// Returns the path used to open the active Core-owned collection.
  Future<String> currentCoreCollectionLocation() async {
    if (!coreOwnsCollection || _openProfile == null || _coreBackend == null) {
      throw StateError('No active Core collection location.');
    }
    return _locationForProfile(_openProfile!);
  }

  /// Reads media beside the active Core-owned collection without opening a
  /// second collection or media database connection.
  Future<Stream<List<int>>?> readCoreMedia(String filename) async {
    if (!coreOwnsCollection) {
      throw StateError('The active collection is not owned by Anki Core.');
    }
    return platform.readCoreMedia(
      await currentCoreCollectionLocation(),
      filename,
    );
  }

  /// Stages collection media for Core APIs that require an absolute path.
  /// The platform adapter validates the basename and cleans up after action.
  Future<T> withStagedCoreMediaFile<T>(
    String filename,
    List<int> bytes,
    Future<T> Function(String path) action,
  ) async {
    if (!coreOwnsCollection) {
      throw StateError('The active collection is not owned by Anki Core.');
    }
    return platform.withStagedCoreMediaFile(filename, bytes, action);
  }

  /// Creates an isolated backup directory for the collection held by a
  /// [withCoreCollection] lease.
  final Future<String> Function(String, bool) _backupDestination;
  Future<String> coreBackupDestination(String location, bool force) =>
      _backupDestination(location, force);
  Future<String> ensureCoreBackupDirectoryForCollection(
    String collectionLocation,
  ) => _ensureCoreBackupDirectory(collectionLocation);

  /// Returns the active profile's regular Core backup packages, newest first.
  Future<List<({String path, int size, DateTime modified})>>
  listCoreBackupsForCollection(String collectionLocation) =>
      _listCoreBackupFiles(collectionLocation);

  /// Runs an existing generated protobuf backend method on the active Core
  /// collection, preserving request and response bytes without ID conversion.
  Future<Uint8List> runCoreServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
    String? operationKey,
    String? waitForOperationKey,
    bool repeatWhileOperationActive = false,
  }) => _runCoreCall(
    (backend) => backend.runServiceMethod(
      serviceId,
      methodId,
      protobufRequest,
      allowConcurrent: allowConcurrent,
    ),
    operationWithStart: (backend, onStarted) =>
        backend is CoreBackendTransportWithStartAck
        ? (backend as CoreBackendTransportWithStartAck)
              .runServiceMethodWithStartAck(
                serviceId,
                methodId,
                protobufRequest,
                allowConcurrent: allowConcurrent,
                onStarted: onStarted,
              )
        : _runServiceMethodWithStartCallback(
            backend,
            serviceId,
            methodId,
            protobufRequest,
            allowConcurrent: allowConcurrent,
            onStarted: onStarted,
          ),
    allowConcurrent: allowConcurrent,
    operationKey: operationKey,
    waitForOperationKey: waitForOperationKey,
    repeatWhileOperationActive: repeatWhileOperationActive,
  );

  /// Keeps the active Core backend and its collection path bound together for
  /// an operation that may await before issuing a Core service request.
  Future<T> withCoreCollection<T>(
    Future<T> Function(CoreBackendTransport backend, String collectionPath)
    operation, {
    bool exclusive = false,
  }) {
    final result = _runCoreCall((backend) async {
      final profile = _openProfile;
      if (profile == null) throw StateError('No active Core collection.');
      final collectionPath = await _locationForProfile(profile);
      return operation(backend, collectionPath);
    }, exclusive: exclusive);
    if (!exclusive) return result;
    return result;
  }

  /// Prevents new Core calls after an operation cannot restore the open
  /// collection. A later [openCore] will close and recreate the backend.
  void markCoreCollectionUnavailable() {
    _invalidateCoreAdvisory();
    _coreCallsAccepted = false;
    _coreCollectionAvailable = false;
    _coreCollectionWasConsumed = true;
    _initialized = false;
    _closeNeedsRetry = true;
  }

  /// A switch/close/open requested while Core is importing disqualifies the
  /// captured request even if the same profile is selected again afterwards.
  CommittedCollectionReopen? Function() captureCommittedImportReopen(
    CoreBackendTransport owner,
  ) {
    final profile = _openProfile;
    final lifecycle = _collectionLifecycle;
    return () {
      if (profile == null ||
          !identical(_collectionLifecycle, lifecycle) ||
          !identical(_coreBackend, owner) ||
          _selectedProfile != profile ||
          _openProfile != profile) {
        return null;
      }
      final recovery = CommittedCollectionReopen._(this, profile, lifecycle);
      _pendingCommittedReopen = recovery;
      _committedReopenChanges.add(recovery);
      return recovery;
    };
  }

  CommittedCollectionReopen? committedImportRecoveryFor(String? profileId) {
    final recovery = _pendingCommittedReopen;
    return recovery != null &&
            recovery._profile.value == profileId &&
            _isPendingCommittedReopen(recovery)
        ? recovery
        : null;
  }

  bool _isPendingCommittedReopen(CommittedCollectionReopen recovery) =>
      identical(_pendingCommittedReopen, recovery) &&
      identical(_collectionLifecycle, recovery._lifecycle) &&
      _selectedProfile == recovery._profile;

  Future<bool> _reopenCommitted(
    CommittedCollectionReopen recovery,
    bool Function() stillCurrent,
    void Function()? invalidateUndo,
  ) async {
    bool eligible() => _isPendingCommittedReopen(recovery) && stillCurrent();
    if (recovery._opening || !eligible()) return false;
    return withCoreAdvisoryTransition(() async {
      recovery._opening = true;
      recovery._reopenFailed = false;
      _committedReopenChanges.add(recovery);
      try {
        return await _serializeOperation(() async {
          if (!eligible()) return false;
          final opened = await _openCore(recovery._profile, admit: eligible);
          if (!opened || !_isPendingCommittedReopen(recovery)) return false;
          _pendingCommittedReopen = null;
          recovery._reopened = true;
          // This callback targets the stable repository, not the initiating view.
          invalidateUndo?.call();
          return true;
        });
      } on Object {
        if (_isPendingCommittedReopen(recovery)) recovery._reopenFailed = true;
        rethrow;
      } finally {
        recovery._opening = false;
        _committedReopenChanges.add(recovery);
      }
    });
  }

  /// Uses Anki Core's pinned answer comparison implementation.
  Future<String> compareAnswer({
    required String expected,
    required String provided,
    required bool combining,
  }) async {
    final response = await runCoreServiceMethod(
      _backendCardRenderingServiceId,
      _compareAnswerMethodId,
      CompareAnswerRequest(
        expected: expected,
        provided: provided,
        combining: combining,
      ).writeToBuffer(),
    );
    return generic.String.fromBuffer(response).val;
  }

  /// Reads the selected field and compares it while holding one active-Core
  /// call lease, so a profile switch cannot split lookup from comparison.
  Future<String> compareCoreTypeAnswerField({
    required int cardId,
    required String fieldName,
    required String provided,
    required bool combining,
    required bool cloze,
  }) => _runCoreCall((backend) async {
    final request = utf8.encode(
      jsonEncode({
        'kind': 'query',
        'first_row_only': false,
        'sql': '''SELECT cards.ord, notes.flds, fields.ord, fields.name
            FROM cards
            JOIN notes ON notes.id = cards.nid
            JOIN fields ON fields.ntid = notes.mid
            WHERE cards.id = ? AND fields.name = ? ORDER BY fields.ord''',
        'args': [cardId, fieldName],
      }),
    );
    final rows = jsonDecode(
      utf8.decode(await backend.runDbCommand(Uint8List.fromList(request))),
    ) as List<Object?>;
    String? rawExpected;
    var ordinal = 0;
    for (final rawRow in rows) {
      final row = rawRow as List<Object?>;
      if (row.length < 4 || row[3] != fieldName) continue;
      final values = (row[1] as String).split('\x1f');
      final fieldIndex = row[2] as int;
      if (fieldIndex < 0 || fieldIndex >= values.length) break;
      ordinal = row[0] as int;
      rawExpected = values[fieldIndex];
      break;
    }
    if (rawExpected == null) {
      throw StateError('The type-answer field is unavailable.');
    }
    final clozeIndex = cloze ? (ordinal + 1).toSigned(32) : 0;
    final expected = clozeIndex == 0
        ? rawExpected
        : typeAnswerContentForCloze(rawExpected, clozeIndex) ?? '';
    final response = await backend.runServiceMethod(
      _backendCardRenderingServiceId,
      _compareAnswerMethodId,
      CompareAnswerRequest(
        expected: expected,
        provided: provided,
        combining: combining,
      ).writeToBuffer(),
    );
    return generic.String.fromBuffer(response).val;
  });

  /// Runs a Core collection DB command in its existing JSON byte format.
  Future<Uint8List> runCoreDbCommand(Uint8List jsonRequest) =>
      _runCoreCall((backend) => backend.runDbCommand(jsonRequest));

  CoreBackendTransport _requireCoreBackend() {
    final backend = _coreBackend;
    if (!coreOwnsCollection || backend == null) {
      throw StateError('No Anki Core collection is open.');
    }
    return backend;
  }

  Future<T> _runCoreCall<T>(
    Future<T> Function(CoreBackendTransport) operation, {
    Future<T> Function(CoreBackendTransport, void Function())?
    operationWithStart,
    bool allowConcurrent = false,
    bool exclusive = false,
    bool allowDuringLifecycle = false,
    String? operationKey,
    String? waitForOperationKey,
    bool repeatWhileOperationActive = false,
  }) async {
    if (!_coreCallsAccepted && !allowDuringLifecycle) {
      throw StateError('The active Anki Core collection is changing profiles.');
    }
    if (!_coreCollectionAvailable) {
      throw StateError('No Anki Core collection is available.');
    }
    final backend = _requireCoreBackend();
    _CoreOperationTicket? operationTicket;
    if (operationKey != null) {
      operationTicket = _CoreOperationTicket();
      _coreOperationStarts
          .putIfAbsent(operationKey, () => [])
          .add(operationTicket);
    }
    void markOperationStarted() {
      if (operationTicket != null && !operationTicket.started.isCompleted) {
        operationTicket.started.complete();
      }
    }

    void checkConcurrentAdmission() {
      if (!_coreCollectionAvailable ||
          (!_coreCallsAccepted && waitForOperationKey == null)) {
        throw StateError('No Anki Core collection is available.');
      }
    }

    final completed = Completer<void>();
    final call = completed.future;
    _activeCoreCalls.add(call);
    try {
      if (allowConcurrent) {
        final queued = waitForOperationKey == null
            ? null
            : _coreOperationStarts[waitForOperationKey];
        _CoreOperationTicket? targetOperation;
        if (queued != null) {
          for (final candidate in queued) {
            if (!candidate.finished.isCompleted) {
              targetOperation = candidate;
              break;
            }
          }
        }
        while (_exclusiveCoreOperationActive) {
          await _exclusiveCoreOperationCompleted!.future;
          checkConcurrentAdmission();
        }
        if (targetOperation != null) {
          await targetOperation.started.future;
        }
        checkConcurrentAdmission();
        while (_exclusiveCoreOperationActive) {
          await _exclusiveCoreOperationCompleted!.future;
          checkConcurrentAdmission();
        }
        final concurrentCompleted = Completer<void>();
        final concurrentCall = concurrentCompleted.future;
        _activeConcurrentCoreCalls.add(concurrentCall);
        try {
          if (repeatWhileOperationActive && targetOperation != null) {
            T? lastResult;
            while (!targetOperation.finished.isCompleted) {
              checkConcurrentAdmission();
              lastResult = await _runCoreOperation(
                backend,
                operation,
                operationWithStart,
                markOperationStarted,
              );
              if (!targetOperation.finished.isCompleted) {
                await Future.any([
                  targetOperation.finished.future,
                  Future<void>.delayed(const Duration(milliseconds: 250)),
                ]);
              }
            }
            return lastResult ?? (Uint8List(0) as T);
          }
          return await _runCoreOperation(
            backend,
            operation,
            operationWithStart,
            markOperationStarted,
          );
        } finally {
          concurrentCompleted.complete();
          _activeConcurrentCoreCalls.remove(concurrentCall);
        }
      }
      final result = _coreOperationQueue.then((_) async {
        if (operationKey != null && _activeConcurrentCoreCalls.isNotEmpty) {
          // A prior same-key operation may have finished while its control
          // RPC was still in flight. Drain it before starting the next
          // operation, since Core's abort methods do not carry a ticket ID.
          await Future.wait(_activeConcurrentCoreCalls.toList());
        }
        if (exclusive) {
          _exclusiveCoreOperationActive = true;
          final exclusiveCompleted = Completer<void>();
          _exclusiveCoreOperationCompleted = exclusiveCompleted;
          try {
            await Future.wait(_activeConcurrentCoreCalls.toList());
            if (!_coreCollectionAvailable) {
              throw StateError('No Anki Core collection is available.');
            }
            return await _runCoreOperation(
              backend,
              operation,
              operationWithStart,
              markOperationStarted,
            );
          } finally {
            _exclusiveCoreOperationActive = false;
            _exclusiveCoreOperationCompleted = null;
            exclusiveCompleted.complete();
          }
        }
        if (!_coreCollectionAvailable) {
          throw StateError('No Anki Core collection is available.');
        }
        return await _runCoreOperation(
          backend,
          operation,
          operationWithStart,
          markOperationStarted,
        );
      });
      _coreOperationQueue = result.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {},
      );
      return await result;
    } finally {
      if (operationTicket != null) {
        if (!operationTicket.started.isCompleted) {
          operationTicket.started.complete();
        }
        operationTicket.finished.complete();
        final queued = _coreOperationStarts[operationKey];
        queued?.remove(operationTicket);
        if (queued != null && queued.isEmpty) {
          _coreOperationStarts.remove(operationKey);
        }
      }
      completed.complete();
      _activeCoreCalls.remove(call);
    }
  }

  Future<T> _runCoreOperation<T>(
    CoreBackendTransport backend,
    Future<T> Function(CoreBackendTransport) operation,
    Future<T> Function(CoreBackendTransport, void Function())?
    operationWithStart,
    void Function() onStarted,
  ) {
    if (operationWithStart != null) {
      return operationWithStart(backend, onStarted);
    }
    onStarted();
    return operation(backend);
  }

  Future<Uint8List> _runServiceMethodWithStartCallback(
    CoreBackendTransport backend,
    int serviceId,
    int methodId,
    Uint8List request, {
    required bool allowConcurrent,
    required void Function() onStarted,
  }) {
    onStarted();
    return backend.runServiceMethod(
      serviceId,
      methodId,
      request,
      allowConcurrent: allowConcurrent,
    );
  }

  Future<void> _pauseCoreCalls() async {
    _coreCallsAccepted = false;
    while (_activeCoreCalls.isNotEmpty) {
      await Future.wait(_activeCoreCalls.toList());
    }
  }

  /// Whether the active profile's schema and first-create callbacks completed.
  bool isOpenFor(ProfileId id) =>
      _openProfile == id && (_storage != null || _coreCollectionAvailable);

  bool get isInitialized => _initialized;

  ProfileId? get openProfileId =>
      _initialized && !_closeNeedsRetry ? _openProfile : null;

  /// Opens the collection belonging to [profileId], reusing the current
  /// connection when it is already open for that profile. Once a profile has
  /// been selected, other profiles must be selected through AppServices first.
  Future<CollectionSqliteStorage> open(ProfileId profileId) =>
      _serializeOperation(() => _open(profileId));

  /// Opens the profile collection and creates or migrates its schema in one
  /// transaction before startup treats the collection as ready.
  Future<CollectionOpenResult> openOrCreate(
    ProfileId profileId, {
    required CollectionOpenCallbacks Function(CollectionSqliteStorage storage)
    callbacks,
  }) {
    final sqliteTransition = _beginSqliteViewTransition();
    return _serializeOperation(() async {
      try {
        if (coreOwnsCollection) {
          throw UnsupportedError(
            'SQLite schema callbacks are unavailable when Anki Core owns the collection.',
          );
        }
        _initialized = false;
        final storage = await _open(profileId);
        try {
          final result = await openOrCreateCollection(
            storage,
            callbacks(storage),
            serverMode: false,
          );
          _initialized = true;
          return result;
        } catch (_) {
          try {
            await _closeActive();
          } catch (_) {}
          rethrow;
        }
      } finally {
        _finishSqliteViewTransition(sqliteTransition);
      }
    });
  }

  /// Flushes and closes the active collection connection, preserving its file.
  Future<void> close() => withCoreAdvisoryTransition(() {
    final sqliteTransition = _discardCommittedReopen();
    _coreCallsAccepted = false;
    return _finishSqliteViewTransitionAfter(
      sqliteTransition,
      _serializeOperation(() async {
        await _pauseCoreCalls();
        await _closeActive();
      }),
    );
  });

  /// Runs a bounded mutation against the exact SQLite collection captured
  /// earlier, without letting a profile switch or close interleave.
  Future<T> withCapturedSqliteCollection<T>(
    ProfileId profileId,
    CollectionSqliteStorage owner,
    Future<T> Function(CollectionSqliteStorage storage) operation,
  ) => _serializeOperation(() {
    if (coreOwnsCollection ||
        openProfileId != profileId ||
        !identical(_storage, owner)) {
      throw StateError('The active collection changed.');
    }
    return operation(owner);
  });

  /// Runs a profile replacement while blocking profile switches. The
  /// callbacks do not re-enter the lifecycle queue, so callers can atomically
  /// prepare, switch, or roll back the active profile's storage generation.
  Future<T> withActiveProfileLifecycle<T>(
    ProfileId profileId,
    CollectionOpenCallbacks Function(CollectionSqliteStorage) callbacks,
    Future<T> Function(
      Future<void> Function() closeCurrent,
      Future<void> Function() reopenCurrent,
    )
    operation,
  ) => _serializeOperation(() async {
    if (coreOwnsCollection ||
        _selectedProfile != profileId ||
        _openProfile != profileId ||
        _storage == null ||
        !_initialized ||
        _closeNeedsRetry) {
      throw StateError('The requested profile is not the active collection.');
    }

    Future<void> closeCurrent() async {
      await _pauseCoreCalls();
      await _closeActive();
    }

    Future<void> reopenCurrent() async {
      final sqliteTransition = _beginSqliteViewTransition();
      _initialized = false;
      try {
        final storage = await _open(profileId);
        try {
          await openOrCreateCollection(
            storage,
            callbacks(storage),
            serverMode: false,
          );
          _initialized = true;
        } catch (_) {
          try {
            await _closeActive();
          } catch (_) {}
          rethrow;
        }
      } finally {
        _finishSqliteViewTransition(sqliteTransition);
      }
    }

    return operation(closeCurrent, reopenCurrent);
  });

  /// Opens the active profile with pinned Core as the only writable collection
  /// owner. SQLite-backed repositories remain unavailable until they use Core
  /// service commands.
  Future<void> openCore(ProfileId profileId) => withCoreAdvisoryTransition(() {
    final sqliteTransition = _discardCommittedReopen();
    _coreCallsAccepted = false;
    return _finishSqliteViewTransitionAfter(
      sqliteTransition,
      _serializeOperation(() async {
        await _openCore(profileId);
      }),
    );
  });

  Future<bool> _openCore(ProfileId profileId, {bool Function()? admit}) async {
    await _pauseCoreCalls();
    if (admit?.call() == false) return false;
    if (!coreOwnsCollection) {
      throw StateError('This collection runtime is not Core-owned.');
    }
    if (_selectedProfile != null && _selectedProfile != profileId) {
      throw StateError('Collection profile is not the active profile.');
    }
    if (_openProfile == profileId &&
        _coreBackend != null &&
        !_closeNeedsRetry) {
      _coreCollectionAvailable = true;
      _coreCallsAccepted = true;
      return true;
    }
    await _closeActive();
    if (admit?.call() == false) return false;
    final location = await _locationForProfile(profileId);
    if (admit?.call() == false) return false;
    final backend = await _createCoreBackend!(profileId);
    try {
      if (admit?.call() == false) {
        await backend.close();
        return false;
      }
      await _openCoreCollectionForProfile!(profileId, backend, location);
    } catch (_) {
      try {
        await backend.close();
      } catch (_) {
        // Retain a backend that could not be cleaned up so a later close or
        // profile switch can retry instead of losing its native handle.
        _coreBackend = backend;
        _openProfile = profileId;
        _closeNeedsRetry = true;
      }
      rethrow;
    }
    _selectedProfile ??= profileId;
    _openProfile = profileId;
    _coreBackend = backend;
    _initialized = true;
    _coreCollectionAvailable = true;
    _coreCollectionWasConsumed = false;
    _coreCallsAccepted = admit == null || admit();
    // Route disposal after the native open started does not prevent normal
    // use by a later route for the same profile.
    if (admit != null && _pendingCommittedReopen != null) {
      _coreCallsAccepted = true;
    }
    return true;
  }

  /// Flushes committed writes without racing a profile switch or close.
  Future<void> flushPendingWrites() => _serializeOperation(() async {
    if (coreOwnsCollection) {
      if (_coreBackend == null) return;
      // The bridge executes commands serially and Core commits collection
      // writes before returning. This read acts as a barrier for writes already
      // submitted to the transport without opening another SQLite connection.
      await _runCoreCall(
        (backend) => backend.runDbCommand(
          Uint8List.fromList(
            utf8.encode(
              '{"kind":"query","sql":"SELECT 1","args":[],"first_row_only":true}',
            ),
          ),
        ),
        allowDuringLifecycle: true,
      );
      return;
    }
    final storage = _storage;
    if (storage == null) return;
    await storage.flushPendingWrites();
  });

  /// Closes the old collection, persists the selection, and blocks stale
  /// profile opens as one serialized lifecycle operation.
  Future<void> switchProfile(
    ProfileId targetProfileId,
    Future<void> Function() persistSelection,
  ) => withCoreAdvisoryTransition(() {
    final sqliteTransition = _discardCommittedReopen();
    _coreCallsAccepted = false;
    return _finishSqliteViewTransitionAfter(
      sqliteTransition,
      _serializeOperation(() async {
        await _pauseCoreCalls();
        if (_openProfile != null &&
            (_openProfile != targetProfileId || _closeNeedsRetry)) {
          await _closeActive();
        }
        await persistSelection();
        _selectedProfile = targetProfileId;
        if (_openProfile == targetProfileId && !_closeNeedsRetry) {
          _coreCallsAccepted = true;
        }
      }),
    );
  });

  Future<T> _serializeOperation<T>(Future<T> Function() operation) {
    final result = _operationQueue.then((_) => operation());
    _operationQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<CollectionSqliteStorage> _open(ProfileId profileId) async {
    if (coreOwnsCollection) {
      throw UnsupportedError(
        'A SQLite storage adapter is unavailable when Anki Core owns the collection.',
      );
    }
    if (_selectedProfile != null && _selectedProfile != profileId) {
      throw StateError('Collection profile is not the active profile.');
    }
    if (_openProfile == profileId && _storage != null && !_closeNeedsRetry) {
      return _storage!;
    }
    await _closeActive();
    final location = await _locationForProfile(profileId);
    final driver = await _createDriver!(profileId);
    CoreBackendTransport? coreBackend;
    try {
      coreBackend = await _createCoreBackend?.call(profileId);
    } catch (_) {
      try {
        await driver.mediaStorage?.close();
      } catch (_) {}
      rethrow;
    }
    late final CollectionSqliteStorage storage;
    try {
      storage = await CollectionSqliteStorage.open(
        driver: driver,
        location: location,
        options: _optionsForProfile(profileId),
      );
    } catch (_) {
      // Keep the original initialization failure if cleanup also fails.
      try {
        await coreBackend?.close();
      } catch (_) {}
      rethrow;
    }
    _selectedProfile ??= profileId;
    _openProfile = profileId;
    _storage = storage;
    _coreBackend = coreBackend;
    return storage;
  }

  Future<void> _closeActive() async {
    final storage = _storage;
    final coreBackend = _coreBackend;
    final sqliteTransition = storage == null
        ? null
        : _beginSqliteViewTransition(reusePending: true);
    if (storage == null && coreBackend == null) return;
    try {
      if (storage != null) await storage.close();
      if (coreBackend != null) {
        // A failed Core collection-package export may have consumed the
        // collection without updating the native transport's open flag. Drop
        // that backend directly instead of issuing CloseCollection to Core.
        if (!_coreCollectionWasConsumed) await coreBackend.closeCollection();
        await coreBackend.close();
      }
    } catch (_) {
      _closeNeedsRetry = true;
      _finishSqliteViewTransition(sqliteTransition);
      rethrow;
    }
    _storage = null;
    _coreBackend = null;
    _openProfile = null;
    _initialized = false;
    _coreCollectionAvailable = false;
    _coreCollectionWasConsumed = false;
    _closeNeedsRetry = false;
    _finishSqliteViewTransition(sqliteTransition);
  }
}

typedef CollectionOptionsForProfile = CollectionSqliteOptions Function(
  ProfileId profileId,
);

CollectionSqliteOptions _defaultOptions(ProfileId _) =>
    const CollectionSqliteOptions();

/// Builds the target-specific collection runtime behind conditional imports.
Future<CollectionRuntime> createPlatformCollectionRuntime() =>
    platform.createPlatformCollectionRuntime();

/// Profile IDs are arbitrary persisted strings; encode rather than using them
/// as path components so separators and platform-reserved characters cannot
/// escape the profile collection directory.
String collectionProfileKey(ProfileId profileId) =>
    base64Url.encode(utf8.encode(profileId.value)).replaceAll('=', '');

/// Stable, profile-isolated IndexedDB database name for collection media.
String collectionMediaDatabaseName(ProfileId profileId) =>
    'anki.collection.media.v1.${collectionProfileKey(profileId)}';
