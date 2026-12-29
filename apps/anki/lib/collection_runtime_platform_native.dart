/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import 'backup_policy.dart';

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:ffi/ffi.dart';

import 'collection_runtime.dart';
import 'core_collection_flows.dart';
import 'core_backend_transport.dart';

BackupHistoryActions? createWebBackupHistoryFlows(
  CollectionRuntime runtime,
  ProfileId profileId,
  CollectionOpenCallbacks Function(CollectionSqliteStorage) callbacks,
) => null;

Future<CollectionRuntime> createPlatformCollectionRuntime() async {
  final supportDirectory = await getApplicationSupportDirectory();
  final collectionsDirectory = Directory(
    path.join(supportDirectory.path, 'collections'),
  );
  await collectionsDirectory.create(recursive: true);
  Future<String> locationForProfile(ProfileId profileId) async => path.join(
    collectionsDirectory.path,
    collectionProfileKey(profileId),
    'collection.anki2',
  );
  if (!Platform.isLinux &&
      !Platform.isAndroid &&
      !Platform.isIOS &&
      !Platform.isMacOS &&
      !Platform.isWindows) {
    return CollectionRuntime(
      locationForProfile: locationForProfile,
      createDriverForProfile: (profileId) async {
        final mediaDirectory = nativeCollectionMediaDirectoryForProfile(
          collectionsDirectory,
          profileId,
        );
        return nativeCollectionSqliteDriver(
          mediaStorage: DirectoryCollectionMediaStorage(mediaDirectory),
        );
      },
      optionsForProfile: (_) =>
          CollectionSqliteOptions(androidTempStore: Platform.isAndroid),
    );
  }
  return CollectionRuntime(
    locationForProfile: locationForProfile,
    coreOwnsCollection: true,
    createCoreBackend: (_) =>
        createCoreBackendTransport(initRequest: BackendInit().writeToBuffer()),
    openCoreCollectionForProfile: (_, backend, location) async {
      final profileDirectory = Directory(path.dirname(location));
      await profileDirectory.create(recursive: true);
      final mediaDirectory = Directory(
        path.join(profileDirectory.path, 'media'),
      );
      await mediaDirectory.create(recursive: true);
      final collectionFile = File(location);
      await backupLegacyCollectionBeforeCoreMigration(collectionFile);
      await backend.openCollection(
        collectionPath: location,
        mediaFolderPath: mediaDirectory.path,
        mediaDbPath: path.join(profileDirectory.path, 'media.db'),
      );
    },
  );
}

Future<Stream<List<int>>?> readCoreMedia(
  String collectionLocation,
  String filename,
) async => _readCoreMedia(collectionLocation, filename, _readCoreMediaWorker);

@visibleForTesting
Future<Stream<List<int>>?> readCoreMediaWithWorkerForTesting(
  String collectionLocation,
  String filename,
  FutureOr<void> Function(List<dynamic>) workerEntryPoint,
) => _readCoreMedia(collectionLocation, filename, workerEntryPoint);

Future<Stream<List<int>>?> _readCoreMedia(
  String collectionLocation,
  String filename,
  FutureOr<void> Function(List<dynamic>) workerEntryPoint,
) async {
  if (!_isSafeCoreMediaBasename(filename)) return null;
  final messages = ReceivePort();
  final exits = ReceivePort();
  final iterator = StreamIterator<dynamic>(messages);
  Isolate? worker;
  try {
    final spawnedWorker = await Isolate.spawn<List<dynamic>>(
      workerEntryPoint,
      [messages.sendPort, collectionLocation, filename],
      onExit: exits.sendPort,
      onError: messages.sendPort,
      paused: true,
      errorsAreFatal: true,
    );
    worker = spawnedWorker;
    spawnedWorker.addOnExitListener(messages.sendPort);
    spawnedWorker.resume(spawnedWorker.pauseCapability!);

    if (!await iterator.moveNext()) {
      throw FileSystemException('Core media reader stopped unexpectedly');
    }
    final ready = _decodeCoreMediaMessage(iterator.current);
    if (ready.type == 'missing') {
      await iterator.cancel();
      messages.close();
      await _waitForCoreMediaWorkerCleanup(exits, spawnedWorker);
      return null;
    }
    if (ready.type == 'error') {
      throw FileSystemException('Unable to read Core media file');
    }
    if (ready.type != 'ready' || ready.controlPort == null) {
      throw FileSystemException('Core media reader stopped unexpectedly');
    }
    return _streamCoreMediaWorker(
      iterator,
      messages,
      ready.controlPort!,
      spawnedWorker,
      exits,
    );
  } catch (_) {
    await iterator.cancel();
    messages.close();
    if (worker != null) {
      await _waitForCoreMediaWorkerCleanup(exits, worker);
    } else {
      exits.close();
    }
    rethrow;
  }
}

class _CoreMediaWorkerMessage {
  const _CoreMediaWorkerMessage({
    required this.type,
    this.controlPort,
    this.bytes,
  });

  final String type;
  final SendPort? controlPort;
  final TransferableTypedData? bytes;
}

_CoreMediaWorkerMessage _decodeCoreMediaMessage(dynamic message) {
  if (message is Map && message['type'] is String) {
    final type = message['type'] as String;
    switch (type) {
      case 'ready':
        final control = message['control'];
        if (control is SendPort) {
          return _CoreMediaWorkerMessage(type: type, controlPort: control);
        }
        break;
      case 'missing':
      case 'done':
        return _CoreMediaWorkerMessage(type: type);
      case 'chunk':
        final bytes = message['bytes'];
        if (bytes is TransferableTypedData) {
          return _CoreMediaWorkerMessage(type: type, bytes: bytes);
        }
        break;
      case 'error':
        return _CoreMediaWorkerMessage(type: type);
    }
  }
  return const _CoreMediaWorkerMessage(type: 'unexpected');
}

Future<void> _waitForCoreMediaWorkerCleanup(
  ReceivePort exits,
  Isolate worker,
) async {
  try {
    await exits.first.timeout(const Duration(seconds: 3));
  } on TimeoutException {
    worker.kill(priority: Isolate.immediate);
  } finally {
    exits.close();
  }
}

Stream<List<int>> _streamCoreMediaWorker(
  StreamIterator<dynamic> messages,
  ReceivePort messagePort,
  SendPort controlPort,
  Isolate worker,
  ReceivePort exitPort,
) async* {
  try {
    controlPort.send('continue');
    while (await messages.moveNext()) {
      if (messages.current == null) {
        throw FileSystemException('Core media reader stopped unexpectedly');
      }
      final message = _decodeCoreMediaMessage(messages.current);
      switch (message.type) {
        case 'chunk':
          final data = message.bytes!.materialize().asUint8List();
          yield data;
          controlPort.send('continue');
        case 'done':
          return;
        case 'error':
          throw FileSystemException('Unable to read Core media file');
        default:
          throw FileSystemException('Core media reader stopped unexpectedly');
      }
    }
    throw FileSystemException('Core media reader stopped unexpectedly');
  } finally {
    controlPort.send('cancel');
    await messages.cancel();
    messagePort.close();
    await _waitForCoreMediaWorkerCleanup(exitPort, worker);
  }
}

Future<void> _readCoreMediaWorker(List<dynamic> message) async {
  final reply = message[0] as SendPort;
  final commands = ReceivePort();
  final commandIterator = StreamIterator<dynamic>(commands);
  final collectionLocation = message[1] as String;
  final filename = message[2] as String;
  var handle = -1;
  try {
    handle = Platform.isWindows
        ? _openCoreMediaWindowsNoFollow(collectionLocation, filename) ?? -1
        : _openCoreMediaRelativeNoFollow(collectionLocation, filename) ?? -1;
    if (handle < 0) {
      reply.send({'type': 'missing'});
      return;
    }
    reply.send({'type': 'ready', 'control': commands.sendPort});
    if (Platform.isWindows) {
      await _streamWindowsHandle(handle, filename, reply, commandIterator);
    } else {
      await _streamPosixHandle(handle, filename, reply, commandIterator);
    }
  } catch (_) {
    reply.send({'type': 'error'});
  } finally {
    await commandIterator.cancel();
    commands.close();
    if (handle >= 0) {
      if (Platform.isWindows) {
        final close = DynamicLibrary.open(
          'kernel32.dll',
        ).lookupFunction<_CloseHandleNative, _CloseHandleDart>('CloseHandle');
        close(Pointer<Void>.fromAddress(handle));
      } else {
        DynamicLibrary.process().lookupFunction<_CloseNative, _CloseDart>(
          'close',
        )(handle);
      }
    }
  }
}

Future<void> _streamPosixHandle(
  int fd,
  String filename,
  SendPort reply,
  StreamIterator<dynamic> commands,
) async {
  final libc = DynamicLibrary.process();
  final read = libc.lookupFunction<_ReadNative, _ReadDart>('read');
  final buffer = calloc<Uint8>(32 * 1024);
  try {
    while (await _nextMediaCommand(commands)) {
      final count = read(fd, buffer, 32 * 1024);
      if (count == 0) {
        reply.send({'type': 'done'});
        return;
      }
      if (count < 0) {
        throw FileSystemException('Unable to read Core media file', filename);
      }
      reply.send({
        'type': 'chunk',
        'bytes': TransferableTypedData.fromList([buffer.asTypedList(count)]),
      });
    }
  } finally {
    calloc.free(buffer);
  }
}

Future<void> _streamWindowsHandle(
  int handle,
  String filename,
  SendPort reply,
  StreamIterator<dynamic> commands,
) async {
  final kernel = DynamicLibrary.open('kernel32.dll');
  final readFile = kernel.lookupFunction<_ReadFileNative, _ReadFileDart>(
    'ReadFile',
  );
  final buffer = calloc<Uint8>(32 * 1024);
  final count = calloc<Uint32>();
  try {
    while (await _nextMediaCommand(commands)) {
      count.value = 0;
      if (readFile(
            Pointer<Void>.fromAddress(handle),
            buffer,
            32 * 1024,
            count,
            nullptr,
          ) ==
          0) {
        throw FileSystemException('Unable to read Core media file', filename);
      }
      if (count.value == 0) {
        reply.send({'type': 'done'});
        return;
      }
      reply.send({
        'type': 'chunk',
        'bytes': TransferableTypedData.fromList([
          buffer.asTypedList(count.value),
        ]),
      });
    }
  } finally {
    calloc.free(buffer);
    calloc.free(count);
  }
}

Future<bool> _nextMediaCommand(StreamIterator<dynamic> commands) async {
  try {
    if (!await commands.moveNext().timeout(const Duration(minutes: 5))) {
      return false;
    }
    return commands.current == 'continue';
  } on TimeoutException {
    throw FileSystemException(
      'Core media stream timed out waiting for a reader',
    );
  }
}

int? _openCoreMediaRelativeNoFollow(
  String collectionLocation,
  String filename,
) {
  final libc = DynamicLibrary.process();
  final open = libc.lookupFunction<_OpenNative, _OpenDart>('open');
  final openat = libc.lookupFunction<_OpenAtNative, _OpenAtDart>('openat');
  final fstat = libc.lookupFunction<_FstatNative, _FstatDart>(
    Platform.isMacOS && Abi.current() == Abi.macosX64
        ? 'fstat\$INODE64'
        : 'fstat',
  );
  final close = libc.lookupFunction<_CloseNative, _CloseDart>('close');
  final isApple = Platform.isMacOS || Platform.isIOS;
  final armLinuxAbi = const {
    Abi.androidArm,
    Abi.androidArm64,
    Abi.linuxArm,
    Abi.linuxArm64,
  }.contains(Abi.current());
  final directoryFlag = isApple
      ? 0x100000
      : armLinuxAbi
      ? 0x4000
      : 0x10000;
  final noFollowFlag = isApple
      ? 0x100
      : armLinuxAbi
      ? 0x8000
      : 0x20000;
  final closeOnExecFlag = isApple ? 0x1000000 : 0x80000;
  final baseFlags = noFollowFlag | closeOnExecFlag;
  final nonBlockFlag = isApple ? 0x4 : 0x800;
  final parentPath = path.dirname(collectionLocation).toNativeUtf8();
  final mediaName = 'media'.toNativeUtf8();
  final mediaFilename = filename.toNativeUtf8();
  final statBuffer = calloc<Uint8>(512);
  var parentFd = -1;
  var mediaFd = -1;
  var mediaFdFile = -1;
  try {
    parentFd = open(parentPath, directoryFlag | closeOnExecFlag);
    if (parentFd < 0) return null;
    mediaFd = openat(parentFd, mediaName, directoryFlag | baseFlags);
    if (mediaFd < 0) return null;
    mediaFdFile = openat(mediaFd, mediaFilename, baseFlags | nonBlockFlag);
    if (mediaFdFile < 0) return null;
    if (fstat(mediaFdFile, statBuffer) != 0 ||
        !_isRegularFileMode(statBuffer)) {
      return null;
    }
    final safeFd = mediaFdFile;
    mediaFdFile = -1;
    return safeFd;
  } finally {
    if (mediaFdFile >= 0) close(mediaFdFile);
    if (mediaFd >= 0) close(mediaFd);
    if (parentFd >= 0) close(parentFd);
    malloc.free(parentPath);
    malloc.free(mediaName);
    malloc.free(mediaFilename);
    calloc.free(statBuffer);
  }
}

bool _isRegularFileMode(Pointer<Uint8> statBuffer) {
  final abi = Abi.current();
  if (abi == Abi.macosArm64 ||
      abi == Abi.macosX64 ||
      abi == Abi.iosArm ||
      abi == Abi.iosArm64 ||
      abi == Abi.iosX64) {
    return (statBuffer.cast<Uint16>() + 2).value & 0xf000 == 0x8000;
  }
  final modeOffset = switch (abi) {
    Abi.linuxX64 || Abi.androidX64 => 24,
    Abi.linuxArm ||
    Abi.linuxArm64 ||
    Abi.linuxIA32 ||
    Abi.linuxRiscv32 ||
    Abi.linuxRiscv64 ||
    Abi.androidArm ||
    Abi.androidArm64 ||
    Abi.androidIA32 ||
    Abi.androidRiscv64 => 16,
    _ => -1,
  };
  if (modeOffset < 0) return false;
  return (statBuffer.cast<Uint32>() + (modeOffset ~/ 4)).value & 0xf000 ==
      0x8000;
}

int? _openCoreMediaWindowsNoFollow(String collectionLocation, String filename) {
  final kernel = DynamicLibrary.open('kernel32.dll');
  final createFile = kernel
      .lookupFunction<_CreateFileWNative, _CreateFileWDart>('CreateFileW');
  final getInfo = kernel.lookupFunction<_GetFileInfoNative, _GetFileInfoDart>(
    'GetFileInformationByHandleEx',
  );
  final getFinalPath = kernel
      .lookupFunction<_GetFinalPathNative, _GetFinalPathDart>(
        'GetFinalPathNameByHandleW',
      );
  final closeHandle = kernel
      .lookupFunction<_CloseHandleNative, _CloseHandleDart>('CloseHandle');
  final mediaPath = path
      .join(path.dirname(collectionLocation), 'media')
      .toNativeUtf16();
  final dirInfo = calloc<_FileAttributeTagInfo>();
  final fileInfo = calloc<_FileAttributeTagInfo>();
  final finalDirBuffer = calloc<Uint16>(32768);
  final finalFileBuffer = calloc<Uint16>(32768);
  Pointer<Void> dirHandle = nullptr;
  Pointer<Void> fileHandle = nullptr;
  try {
    dirHandle = createFile(
      mediaPath,
      0x80,
      0x7,
      nullptr,
      3,
      0x02000000 | 0x00200000,
      nullptr,
    );
    if (_isInvalidWindowsHandle(dirHandle) ||
        getInfo(dirHandle, 9, dirInfo, sizeOf<_FileAttributeTagInfo>()) == 0 ||
        (dirInfo.ref.fileAttributes & 0x400) != 0 ||
        (dirInfo.ref.fileAttributes & 0x10) == 0) {
      return null;
    }
    final dirPathLength = getFinalPath(dirHandle, finalDirBuffer, 32768, 0);
    if (dirPathLength == 0 || dirPathLength >= 32768) return null;
    final canonicalDirectory = finalDirBuffer.cast<Utf16>().toDartString(
      length: dirPathLength,
    );
    final stagedPath = path.join(canonicalDirectory, filename).toNativeUtf16();
    try {
      fileHandle = createFile(
        stagedPath,
        0x80000000 | 0x80,
        0x7,
        nullptr,
        3,
        0x00200000,
        nullptr,
      );
    } finally {
      malloc.free(stagedPath);
    }
    if (_isInvalidWindowsHandle(fileHandle) ||
        getInfo(fileHandle, 9, fileInfo, sizeOf<_FileAttributeTagInfo>()) ==
            0 ||
        (fileInfo.ref.fileAttributes & 0x400) != 0) {
      return null;
    }
    final filePathLength = getFinalPath(fileHandle, finalFileBuffer, 32768, 0);
    if (filePathLength == 0 || filePathLength >= 32768) return null;
    final canonicalFile = finalFileBuffer.cast<Utf16>().toDartString(
      length: filePathLength,
    );
    String normalizedPath(String value) => value
        .replaceAll('/', '\\')
        .replaceFirst(RegExp(r'\\+$'), '')
        .toLowerCase();
    if (normalizedPath(path.dirname(canonicalFile)) !=
        normalizedPath(canonicalDirectory)) {
      return null;
    }
    final safeHandle = fileHandle.address;
    fileHandle = nullptr;
    return safeHandle;
  } finally {
    if (!_isInvalidWindowsHandle(fileHandle)) closeHandle(fileHandle);
    if (!_isInvalidWindowsHandle(dirHandle)) closeHandle(dirHandle);
    malloc.free(mediaPath);
    calloc.free(dirInfo);
    calloc.free(fileInfo);
    calloc.free(finalDirBuffer);
    calloc.free(finalFileBuffer);
  }
}

bool _isInvalidWindowsHandle(Pointer<Void> handle) =>
    handle == nullptr ||
    handle.address == -1 ||
    handle.address == (1 << (sizeOf<IntPtr>() * 8)) - 1;

final class _FileAttributeTagInfo extends Struct {
  @Uint32()
  external int fileAttributes;

  @Uint32()
  external int reparseTag;
}

typedef _CreateFileWNative = Pointer<Void> Function(
  Pointer<Utf16>,
  Uint32,
  Uint32,
  Pointer<Void>,
  Uint32,
  Uint32,
  Pointer<Void>,
);
typedef _CreateFileWDart = Pointer<Void> Function(
  Pointer<Utf16>,
  int,
  int,
  Pointer<Void>,
  int,
  int,
  Pointer<Void>,
);
typedef _GetFileInfoNative = Int32 Function(
  Pointer<Void>,
  Int32,
  Pointer<_FileAttributeTagInfo>,
  Uint32,
);
typedef _GetFileInfoDart = int Function(
  Pointer<Void>,
  int,
  Pointer<_FileAttributeTagInfo>,
  int,
);
typedef _GetFinalPathNative = Uint32 Function(
  Pointer<Void>,
  Pointer<Uint16>,
  Uint32,
  Uint32,
);
typedef _GetFinalPathDart = int Function(
  Pointer<Void>,
  Pointer<Uint16>,
  int,
  int,
);
typedef _ReadFileNative = Int32 Function(
  Pointer<Void>,
  Pointer<Uint8>,
  Uint32,
  Pointer<Uint32>,
  Pointer<Void>,
);
typedef _ReadFileDart = int Function(
  Pointer<Void>,
  Pointer<Uint8>,
  int,
  Pointer<Uint32>,
  Pointer<Void>,
);
typedef _CloseHandleNative = Int32 Function(Pointer<Void>);
typedef _CloseHandleDart = int Function(Pointer<Void>);

typedef _OpenNative = Int32 Function(Pointer<Utf8>, Int32);
typedef _OpenDart = int Function(Pointer<Utf8>, int);
typedef _OpenAtNative = Int32 Function(Int32, Pointer<Utf8>, Int32);
typedef _OpenAtDart = int Function(int, Pointer<Utf8>, int);
typedef _ReadNative = IntPtr Function(Int32, Pointer<Uint8>, IntPtr);
typedef _ReadDart = int Function(int, Pointer<Uint8>, int);
typedef _FstatNative = Int32 Function(Int32, Pointer<Uint8>);
typedef _FstatDart = int Function(int, Pointer<Uint8>);
typedef _CloseNative = Int32 Function(Int32);
typedef _CloseDart = int Function(int);

Future<T> withStagedCoreMediaFile<T>(
  String filename,
  List<int> bytes,
  Future<T> Function(String path) action,
) async {
  if (!_isSafeCoreMediaBasename(filename)) {
    throw ArgumentError.value(filename, 'filename', 'Invalid Anki media name');
  }
  final directory = await Directory.systemTemp.createTemp(
    'anki-image-occlusion-',
  );
  try {
    final staged = File(path.join(directory.path, filename));
    await staged.create(exclusive: true);
    await staged.writeAsBytes(Uint8List.fromList(bytes), flush: true);
    return await action(staged.path);
  } finally {
    await directory.delete(recursive: true);
  }
}

bool _isSafeCoreMediaBasename(String filename) {
  try {
    validateAnkiMediaFilename(filename);
  } on ArgumentError {
    return false;
  }
  return path.basename(filename) == filename &&
      filename != '.' &&
      filename != '..' &&
      !filename.runes.any(
        (rune) => rune < 0x20 || (0x7f <= rune && rune <= 0x9f),
      );
}

Future<String> ensureCoreBackupDirectory(
  String collectionLocation, {
  bool? force,
}) async {
  final backupPath = path.join(path.dirname(collectionLocation), 'backups');
  final entryType = await FileSystemEntity.type(backupPath, followLinks: false);
  if (entryType == FileSystemEntityType.link) {
    throw FileSystemException(
      'Backup directory must not be a symlink',
      backupPath,
    );
  }
  final backupDirectory = Directory(backupPath);
  await backupDirectory.create(recursive: true);
  // Core thins every timestamped file in its destination, including on
  // a forced save. Isolate each safety/manual copy and leave legacy files
  // untouched. Only the automatic subdirectory is subject to retention.
  if (force == true) return (await backupDirectory.createTemp('manual-')).path;
  if (force == false) {
    var prune = false;
    try {
      prune =
          await SharedPreferencesAsync().getBool(
            pruningKey(collectionLocation),
          ) ??
          false;
    } on Object {
      // If local preferences are unavailable, preserve every snapshot.
    }
    final auto = Directory(
      path.join(backupPath, prune ? 'automatic' : 'protected'),
    );
    if (await FileSystemEntity.type(auto.path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw FileSystemException(
        'Backup directory must not be a symlink',
        auto.path,
      );
    }
    await auto.create();
    if (prune) {
      await _checkAutomaticBackupDirectory(
        collectionLocation,
        backupDirectory,
        auto,
      );
    } else {
      // Core checks the interval using all entries, but only thins files
      // with its exact timestamp format. Preserve timestamps by renaming
      // before the next backup, even after an interrupted previous save.
      await for (final file in auto.list(followLinks: false)) {
        if (file is! File ||
            !_coreBackupName.hasMatch(path.basename(file.path))) {
          continue;
        }
        var index = 0;
        String target;
        do {
          target = path.join(
            auto.path,
            'kept-${index++}-${path.basename(file.path)}',
          );
        } while (await FileSystemEntity.type(target, followLinks: false) !=
            FileSystemEntityType.notFound);
        await file.rename(target);
      }
    }
    return auto.path;
  }
  return backupDirectory.path;
}

// Pinned Core e64c6b1 backup.rs uses Chrono 0.4.41's numeric parser,
// not the fixed-width output pattern. It accepts leading Rust whitespace,
// unpadded units, signed years and leap seconds. This deliberately wider
// envelope contains every parseable Core name as well as malformed names
// in the reserved numeric backup namespace. Clearly unrelated entries
// (exports, manual prefixes, other extensions/case) remain untouched.
bool _isPotentialCoreBackupName(String name) {
  const prefix = 'backup-';
  const suffix = '.colpkg';
  if (!name.startsWith(prefix) || !name.endsWith(suffix)) return false;
  bool digit = false;
  for (final c
      in name.substring(prefix.length, name.length - suffix.length).runes) {
    if (c >= 0x30 && c <= 0x39) {
      digit = true;
      continue;
    }
    final whitespace =
        (c >= 0x0009 && c <= 0x000d) ||
        c == 0x0020 ||
        c == 0x0085 ||
        c == 0x00a0 ||
        c == 0x1680 ||
        (c >= 0x2000 && c <= 0x200a) ||
        (c >= 0x2028 && c <= 0x2029) ||
        c == 0x202f ||
        c == 0x205f ||
        c == 0x3000;
    if (!whitespace && c != 0x2b && c != 0x2d && c != 0x2e) return false;
  }
  return digit;
}

final _strictAutomaticBackupName = RegExp(
  r'^backup-([0-9]{4})-([0-9]{2})-([0-9]{2})-([0-9]{2})\.([0-9]{2})\.([0-9]{2})\.colpkg$',
);

bool _isCanonicalAutomaticBackupName(String name) {
  final m = _strictAutomaticBackupName.firstMatch(name);
  if (m == null || m.end != name.length) return false;
  final y = int.parse(m[1]!);
  final month = int.parse(m[2]!);
  final day = int.parse(m[3]!);
  final h = int.parse(m[4]!);
  final min = int.parse(m[5]!);
  final sec = int.parse(m[6]!);
  if (y < 1 || h > 23 || min > 59 || sec > 59) return false;
  bool matches(DateTime d) =>
      d.year == y &&
      d.month == month &&
      d.day == day &&
      d.hour == h &&
      d.minute == min &&
      d.second == sec;
  // UTC rejects normalized Gregorian dates, local rejects nonexistent DST
  // times. Ambiguous folds are fine: only wall-time components are checked.
  return matches(DateTime.utc(y, month, day, h, min, sec)) &&
      matches(DateTime(y, month, day, h, min, sec));
}

Future<void> _checkAutomaticBackupDirectory(
  String collectionLocation,
  Directory backups,
  Directory automatic,
) async {
  Never reject(String location) => throw FileSystemException(
    'Automatic backup cleanup refused: unsafe backup entry or directory',
    location,
  );
  Future<String> checkChildDirectory(Directory directory, String parent) async {
    if (await FileSystemEntity.type(directory.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      reject(directory.path);
    }
    final resolved = await directory.resolveSymbolicLinks();
    if (!path.equals(
      resolved,
      path.join(parent, path.basename(directory.path)),
    )) {
      reject(directory.path);
    }
    return resolved;
  }

  final profile = await Directory(path.dirname(collectionLocation))
      .resolveSymbolicLinks();
  final root = await checkChildDirectory(backups, profile);
  final owned = await checkChildDirectory(automatic, root);
  Future<FileStat> checkedFile(File file, String name) async {
    if (!path.equals(
          path.dirname(path.normalize(file.path)),
          path.normalize(automatic.path),
        ) ||
        await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.file) {
      reject(file.path);
    }
    if (!path.equals(
      await file.resolveSymbolicLinks(),
      path.join(owned, name),
    )) {
      reject(file.path);
    }
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file ||
        stat.size <= 0 ||
        (!Platform.isWindows && (stat.mode & 0xf000) != 0x8000)) {
      reject(file.path);
    }
    return stat;
  }

  // Full immediate census under the caller's exclusive Core collection
  // lease. Never trust the filtered history list or the retention preview.
  // This is a structural preflight, not a collection-package integrity or
  // external filesystem race guarantee. A nonempty corrupt package may
  // still satisfy it; no new retention policy/zero values are enabled.
  await for (final entry in automatic.list(followLinks: false)) {
    final name = path.basename(entry.path);
    if (!_isPotentialCoreBackupName(name)) continue;
    if (!_isCanonicalAutomaticBackupName(name) || entry is! File) {
      reject(entry.path);
    }
    final file = File(entry.path);
    final before = await checkedFile(file, name);
    final reader = await file.open(mode: FileMode.read);
    try {
      if (await reader.length() != before.size ||
          (await reader.read(1)).length != 1) {
        reject(file.path);
      }
    } finally {
      await reader.close();
    }
    final after = await checkedFile(file, name);
    if (after.size != before.size || after.modified != before.modified) {
      reject(file.path);
    }
  }
  // Reject directory replacement detectable at census completion. The
  // subsequent filename-based upstream RPC cannot exclude external writers.
  if (!path.equals(await checkChildDirectory(backups, profile), root) ||
      !path.equals(await checkChildDirectory(automatic, root), owned)) {
    reject(automatic.path);
  }
}

final _coreBackupName = RegExp(
  r'^backup-\d{4}-\d{2}-\d{2}-\d{2}\.\d{2}\.\d{2}\.colpkg$',
);

/// Lists regular Core backup files for this profile, newest first. Symlinks
/// and directories are ignored so a backup entry cannot escape its profile.
Future<List<({String path, int size, DateTime modified})>> listCoreBackupFiles(
  String collectionLocation,
) async {
  final directory = Directory(
    await ensureCoreBackupDirectory(collectionLocation),
  );
  final files = <({String path, int size, DateTime modified})>[];
  final roots = [directory];
  await for (final entry in directory.list(followLinks: false)) {
    if (entry is Directory &&
        RegExp(r'^(automatic|protected|manual-[A-Za-z0-9_-]+)$')
            .hasMatch(path.basename(entry.path))) {
      roots.add(entry);
    }
  }
  for (final root in roots) {
    if (await FileSystemEntity.type(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      continue;
    }
    await for (final entity in root.list(followLinks: false)) {
      final basename = path.basename(entity.path);
      if (entity is! File ||
          !_coreBackupName.hasMatch(
            path.basename(root.path) == 'protected'
                ? basename.replaceFirst(RegExp(r'^kept-\d+-'), '')
                : basename,
          )) {
        continue;
      }
      final type = await FileSystemEntity.type(entity.path, followLinks: false);
      if (type == FileSystemEntityType.file) {
        final stat = await entity.stat();
        if (stat.size > 0) {
          files.add((
            path: entity.path,
            size: stat.size,
            modified: stat.modified,
          ));
        }
      }
    }
  }
  files.sort((a, b) => b.modified.compareTo(a.modified));
  return files;
}

/// Retains the Dart-owned collection before Core can migrate it in place.
Future<void> backupLegacyCollectionBeforeCoreMigration(
  File collectionFile,
) async {
  if (!await collectionFile.exists()) return;
  final backup = File('${collectionFile.path}.pre-core-v1');
  final backupWal = File('${backup.path}-wal');
  final completeMarker = File('${backup.path}.complete');
  final pendingMarker = File('${backup.path}.pending');
  final sourceWal = File('${collectionFile.path}-wal');

  final backupPending = await pendingMarker.exists();
  if (!backupPending &&
      await completeMarker.exists() &&
      await backup.exists()) {
    final markerContents = await completeMarker.readAsString();
    if (markerContents == 'wal' && await backupWal.exists()) return;
    if (markerContents == 'no-wal' && !await backupWal.exists()) return;
  } else if (!backupPending &&
      await backup.exists() &&
      !await completeMarker.exists()) {
    // Adopt backups written by the previous implementation. A database-only
    // backup is incomplete while the source WAL still exists; the old code
    // had not reached Core collection open yet, so that WAL can be recopied.
    final sourceHasWal = await sourceWal.exists();
    final backupHasWal = await backupWal.exists();
    final databaseMatches = await _sameFileContents(collectionFile, backup);
    if (databaseMatches) {
      if (sourceHasWal &&
          (!backupHasWal || !await _sameFileContents(sourceWal, backupWal))) {
        await _replaceFileFromSource(sourceWal, backupWal);
      }
      await _writeCompleteMarker(
        completeMarker,
        backupHasWal || sourceHasWal ? 'wal' : 'no-wal',
      );
    } else {
      // The unmarked database may be a partial copy or an older valid snapshot.
      // Preserve it as unverified and create a new verified snapshot from the
      // active collection before Core can migrate that collection.
      await _preserveUnverifiedLegacyBackup(backup, backupWal);
    }
    if (await completeMarker.exists()) return;
  }

  final stagingDirectory = await Directory(backup.parent.path)
      .createTemp('.pre-core-v1-');
  try {
    final stagedBackup = File(
      path.join(stagingDirectory.path, path.basename(backup.path)),
    );
    final stagedWal = File('${stagedBackup.path}-wal');
    final stagedMarker = File('${stagedBackup.path}.complete');
    final hasWal = await sourceWal.exists();

    await collectionFile.copy(stagedBackup.path);
    if (hasWal) await sourceWal.copy(stagedWal.path);
    await stagedMarker.writeAsString(hasWal ? 'wal' : 'no-wal', flush: true);

    await _writeCompleteMarker(pendingMarker, 'pending');
    if (await completeMarker.exists()) await completeMarker.delete();
    if (await backup.exists()) await backup.delete();
    await stagedBackup.rename(backup.path);
    if (hasWal) {
      if (await backupWal.exists()) await backupWal.delete();
      await stagedWal.rename(backupWal.path);
    } else if (await backupWal.exists()) {
      await backupWal.delete();
    }
    await stagedMarker.rename(completeMarker.path);
    if (await pendingMarker.exists()) await pendingMarker.delete();
  } finally {
    await stagingDirectory.delete(recursive: true);
  }
}

Future<void> _writeCompleteMarker(File marker, String contents) async {
  final stagingDirectory = await Directory(marker.parent.path)
      .createTemp('.pre-core-marker-');
  try {
    final stagedMarker = File(
      path.join(stagingDirectory.path, path.basename(marker.path)),
    );
    await stagedMarker.writeAsString(contents, flush: true);
    if (await marker.exists()) await marker.delete();
    await stagedMarker.rename(marker.path);
  } finally {
    await stagingDirectory.delete(recursive: true);
  }
}

Future<void> _replaceFileFromSource(File source, File destination) async {
  final stagingDirectory = await Directory(destination.parent.path)
      .createTemp('.pre-core-file-');
  try {
    final stagedFile = File(
      path.join(stagingDirectory.path, path.basename(destination.path)),
    );
    await source.copy(stagedFile.path);
    if (await destination.exists()) await destination.delete();
    await stagedFile.rename(destination.path);
  } finally {
    await stagingDirectory.delete(recursive: true);
  }
}

Future<void> _preserveUnverifiedLegacyBackup(
  File backup,
  File backupWal,
) async {
  final unverifiedDirectory = await Directory(backup.parent.path)
      .createTemp('.pre-core-v1-unverified-');
  try {
    await backup.copy(
      path.join(unverifiedDirectory.path, path.basename(backup.path)),
    );
    if (await backupWal.exists()) {
      await backupWal.copy(
        path.join(unverifiedDirectory.path, path.basename(backupWal.path)),
      );
    }
    await File(path.join(unverifiedDirectory.path, 'STATUS'))
        .writeAsString('unverified legacy backup', flush: true);
  } catch (_) {
    await unverifiedDirectory.delete(recursive: true);
    rethrow;
  }

  if (await backupWal.exists()) await backupWal.delete();
  await backup.delete();
}

Future<bool> _sameFileContents(File first, File second) async {
  if (await first.length() != await second.length()) return false;
  final firstFile = await first.open();
  final secondFile = await second.open();
  try {
    while (true) {
      final firstChunk = await firstFile.read(64 * 1024);
      final secondChunk = await secondFile.read(64 * 1024);
      if (firstChunk.length != secondChunk.length) return false;
      if (firstChunk.isEmpty) return true;
      for (var index = 0; index < firstChunk.length; index++) {
        if (firstChunk[index] != secondChunk[index]) return false;
      }
    }
  } finally {
    await firstFile.close();
    await secondFile.close();
  }
}

/// Returns the retained native media directory belonging to [profileId].
Directory nativeCollectionMediaDirectoryForProfile(
  Directory collectionsDirectory,
  ProfileId profileId,
) => Directory(
  path.join(
    collectionsDirectory.path,
    collectionProfileKey(profileId),
    'media',
  ),
);
