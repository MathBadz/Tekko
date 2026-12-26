// A test file that is read from and written to the storage chip itself. Dart's
// file API cannot bypass the operating system's file cache, so this calls the C
// library.

import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/benchmark/cpu_workloads.dart' show SeededSequence;
import 'native_memory.dart';

class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// What a storage test needs from a file. Tests replace it with a faulty one.
abstract interface class BlockFile {
  /// Stored by the next [write] and replaced by the next [read].
  Uint8List get buffer;

  void write(int offset, int length);
  void read(int offset, int length);
  void sync();

  /// Forces later reads to come from the storage chip.
  void dropCache();
  void close();
}

/// A file opened with C library calls. Android and iOS share the calls but use
/// different flag values and different ways to skip the cache.
class UncachedFile implements BlockFile {
  UncachedFile._(this._descriptor, this._buffer, this._bufferBytes);

  factory UncachedFile.create(String path, {required int bufferBytes}) {
    final name = allocateBytes(path.length * 4 + 1)!;
    final encoded = systemEncoding.encode(path);
    for (var i = 0; i < encoded.length; i++) {
      name[i] = encoded[i];
    }
    name[encoded.length] = 0;
    final descriptor = _open(
      name,
      _readWrite | (_isDarwin ? _darwinCreate : _linuxCreate),
      _ownerReadWrite,
    );
    releaseBytes(name);
    if (descriptor < 0) {
      throw const StorageException('Could not create the test file.');
    }
    if (_isDarwin) _fcntl(descriptor, _darwinNoCache, 1);

    // Random bytes, because some phones compress data before storing it.
    final buffer = allocateBytes(bufferBytes);
    if (buffer == null) {
      _close(descriptor);
      throw const StorageException('Not enough memory for the test.');
    }
    final sequence = SeededSequence(0x7a11);
    for (var i = 0; i < bufferBytes; i++) {
      buffer[i] = sequence.next(256);
    }
    return UncachedFile._(descriptor, buffer, bufferBytes);
  }

  static final _isDarwin = Platform.isIOS || Platform.isMacOS;

  // From <fcntl.h>. These numbers are fixed parts of each platform's ABI.
  static const _readWrite = 0x2;
  static const _linuxCreate = 0x40 | 0x200;
  static const _darwinCreate = 0x200 | 0x400;
  static const _ownerReadWrite = 0x180;
  static const _darwinNoCache = 48;
  static const _darwinFullSync = 51;
  static const _adviseNormal = 0;
  static const _adviseRandom = 1;
  static const _adviseNotNeeded = 4;

  static final _library = DynamicLibrary.process();
  static final _open = _library
      .lookupFunction<
        Int Function(Pointer<Uint8>, Int, VarArgs<(Int,)>),
        int Function(Pointer<Uint8>, int, int)
      >('open');
  static final _fcntl = _library
      .lookupFunction<
        Int Function(Int, Int, VarArgs<(Int,)>),
        int Function(int, int, int)
      >('fcntl');
  static final _close = _library
      .lookupFunction<Int Function(Int), int Function(int)>('close');
  static final _fsync = _library
      .lookupFunction<Int Function(Int), int Function(int)>('fsync');
  static final _pread = _library
      .lookupFunction<
        IntPtr Function(Int, Pointer<Uint8>, Size, Int64),
        int Function(int, Pointer<Uint8>, int, int)
      >(_isDarwin ? 'pread' : 'pread64');
  static final _pwrite = _library
      .lookupFunction<
        IntPtr Function(Int, Pointer<Uint8>, Size, Int64),
        int Function(int, Pointer<Uint8>, int, int)
      >(_isDarwin ? 'pwrite' : 'pwrite64');
  static final _advise = _library
      .lookupFunction<
        Int Function(Int, Int64, Int64, Int),
        int Function(int, int, int, int)
      >('posix_fadvise64');

  final int _descriptor;
  final Pointer<Uint8> _buffer;
  final int _bufferBytes;

  @override
  Uint8List get buffer => _buffer.asTypedList(_bufferBytes);

  @override
  void write(int offset, int length) {
    if (_pwrite(_descriptor, _buffer, length, offset) != length) {
      throw const StorageException('Writing the test file failed.');
    }
  }

  @override
  void read(int offset, int length) {
    if (_pread(_descriptor, _buffer, length, offset) != length) {
      throw const StorageException('Reading the test file failed.');
    }
  }

  /// On Apple systems fsync returns before the data is permanent, which would
  /// make iPhones look faster than Android phones doing the full job.
  @override
  void sync() {
    final status = _isDarwin
        ? _fcntl(_descriptor, _darwinFullSync, 0)
        : _fsync(_descriptor);
    if (status == -1) {
      throw const StorageException('Saving the test file failed.');
    }
  }

  /// iOS never caches this file, so only Android needs these hints.
  @override
  void dropCache() => _hint(_adviseNotNeeded);
  void expectRandomAccess() => _hint(_adviseRandom);
  void expectSequentialAccess() => _hint(_adviseNormal);

  void _hint(int advice) {
    if (!_isDarwin) _advise(_descriptor, 0, 0, advice);
  }

  @override
  void close() {
    _close(_descriptor);
    releaseBytes(_buffer);
  }
}
