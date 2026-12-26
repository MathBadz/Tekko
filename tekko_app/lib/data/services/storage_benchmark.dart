// Measures storage speed on the storage chip, not the system's file cache.

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import '../../domain/benchmark/benchmark_config.dart';
import '../../domain/benchmark/cpu_workloads.dart' show SeededSequence;
import 'isolate_worker.dart';
import 'uncached_file.dart';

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
    } on StateError {
      // Anything thrown inside the isolate arrives as this.
      throw const StorageException('The storage test could not use its file.');
    } finally {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    }
  }

  static void Function(SendPort) _entry(String path) =>
      (results) => results.send(_measure(path));

  static StorageSamples _measure(String path) {
    final file = UncachedFile.create(
      path,
      bufferBytes: BenchmarkConfig.storageBlockBytes,
    );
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
