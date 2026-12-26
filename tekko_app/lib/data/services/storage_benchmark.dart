// Measures storage speed through the C library, because Dart's file API cannot
// bypass the operating system's file cache.

import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import '../../domain/benchmark/benchmark_config.dart';
import '../../domain/benchmark/cpu_workloads.dart' show SeededSequence;
import 'isolate_worker.dart';

class StorageBenchmarkException implements Exception {
  const StorageBenchmarkException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StorageSamples {
  const StorageSamples({
    required this.readMbPerSecond,
    required this.writeMbPerSecond,
    required this.randomReadIops,
    required this.syncedWriteIops,
  });

  final List<double> readMbPerSecond;
  final List<double> writeMbPerSecond;
  final List<double> randomReadIops;
  final List<double> syncedWriteIops;
}

class StorageBenchmark {
  const StorageBenchmark();

  static const _fileName = 'tekko_storage_test.bin';

  /// Not killed on cancel: stopping mid-write would leak the open test file.
  Future<StorageSamples> measure(String directory, CancelToken token) async {
    final path = '$directory${Platform.pathSeparator}$_fileName';
    final uncancellable = CancelToken();
    try {
      final samples =
          await runWorker(_entry(path), uncancellable).first as StorageSamples;
      token.throwIfCancelled();
      return samples;
    } finally {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    }
  }

  static void Function(SendPort) _entry(String path) =>
      (results) => results.send(_measure(path));

  static StorageSamples _measure(String path) {
    final file = _UncachedFile.create(path);
    final reads = <double>[];
    final writes = <double>[];
    final randomReads = <double>[];
    final syncedWrites = <double>[];
    const blocks =
        BenchmarkConfig.storageFileBytes ~/ BenchmarkConfig.storageBlockBytes;
    const pages =
        BenchmarkConfig.storageFileBytes ~/ BenchmarkConfig.storagePageBytes;
    final sequence = SeededSequence(0x4d2f);

    double perSecond(num amount, Stopwatch watch) =>
        amount * Duration.microsecondsPerSecond / watch.elapsedMicroseconds;
    const megabytes = BenchmarkConfig.storageFileBytes / 1e6;

    try {
      for (var sample = 0; sample < BenchmarkConfig.storageSamples; sample++) {
        var watch = Stopwatch()..start();
        for (var block = 0; block < blocks; block++) {
          file.write(
            block * BenchmarkConfig.storageBlockBytes,
            BenchmarkConfig.storageBlockBytes,
          );
        }
        file.sync();
        writes.add(perSecond(megabytes, watch));

        file.dropCache();
        watch = Stopwatch()..start();
        for (var block = 0; block < blocks; block++) {
          file.read(
            block * BenchmarkConfig.storageBlockBytes,
            BenchmarkConfig.storageBlockBytes,
          );
        }
        reads.add(perSecond(megabytes, watch));

        file
          ..dropCache()
          ..expectRandomAccess();
        watch = Stopwatch()..start();
        for (var i = 0; i < BenchmarkConfig.storageRandomReads; i++) {
          file.read(
            sequence.next(pages) * BenchmarkConfig.storagePageBytes,
            BenchmarkConfig.storagePageBytes,
          );
        }
        randomReads.add(perSecond(BenchmarkConfig.storageRandomReads, watch));

        watch = Stopwatch()..start();
        for (var i = 0; i < BenchmarkConfig.storageSyncedWrites; i++) {
          file
            ..write(
              sequence.next(pages) * BenchmarkConfig.storagePageBytes,
              BenchmarkConfig.storagePageBytes,
            )
            ..sync();
        }
        syncedWrites.add(perSecond(BenchmarkConfig.storageSyncedWrites, watch));
        file.expectSequentialAccess();
      }
    } finally {
      file.close();
    }
    return StorageSamples(
      readMbPerSecond: reads,
      writeMbPerSecond: writes,
      randomReadIops: randomReads,
      syncedWriteIops: syncedWrites,
    );
  }
}

/// A file opened with C library calls. Android and iOS share the calls but use
/// different flag values and different ways to skip the cache.
class _UncachedFile {
  _UncachedFile._(this._descriptor, this._buffer);

  factory _UncachedFile.create(String path) {
    final name = _malloc(path.length * 4 + 1).cast<Uint8>();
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
    _free(name.cast());
    if (descriptor < 0) {
      throw const StorageBenchmarkException('Could not create the test file.');
    }
    if (_isDarwin) _fcntl(descriptor, _darwinNoCache, 1);

    // Random bytes, because some phones compress data before storing it.
    final buffer = _malloc(BenchmarkConfig.storageBlockBytes).cast<Uint8>();
    final sequence = SeededSequence(0x7a11);
    for (var i = 0; i < BenchmarkConfig.storageBlockBytes; i++) {
      buffer[i] = sequence.next(256);
    }
    return _UncachedFile._(descriptor, buffer);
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
  static final _malloc = _library
      .lookupFunction<
        Pointer<Void> Function(Size),
        Pointer<Void> Function(int)
      >('malloc');
  static final _free = _library
      .lookupFunction<
        Void Function(Pointer<Void>),
        void Function(Pointer<Void>)
      >('free');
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

  void write(int offset, int length) {
    if (_pwrite(_descriptor, _buffer, length, offset) != length) {
      throw const StorageBenchmarkException('Writing the test file failed.');
    }
  }

  void read(int offset, int length) {
    if (_pread(_descriptor, _buffer, length, offset) != length) {
      throw const StorageBenchmarkException('Reading the test file failed.');
    }
  }

  /// On Apple systems fsync returns before the data is permanent, which would
  /// make iPhones look faster than Android phones doing the full job.
  void sync() {
    final status = _isDarwin
        ? _fcntl(_descriptor, _darwinFullSync, 0)
        : _fsync(_descriptor);
    if (status == -1) {
      throw const StorageBenchmarkException('Saving the test file failed.');
    }
  }

  /// iOS never caches this file, so only Android needs these hints.
  void dropCache() => _hint(_adviseNotNeeded);
  void expectRandomAccess() => _hint(_adviseRandom);
  void expectSequentialAccess() => _hint(_adviseNormal);

  void _hint(int advice) {
    if (!_isDarwin) _advise(_descriptor, 0, 0, advice);
  }

  void close() {
    _close(_descriptor);
    _free(_buffer.cast());
  }
}
