// Measures processor and memory speed in background isolates.

import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;

import '../../domain/benchmark/benchmark_config.dart';
import '../../domain/benchmark/cpu_workloads.dart';
import '../../domain/benchmark/memory_workloads.dart';
import 'isolate_worker.dart';

class WrongAnswerException implements Exception {
  const WrongAnswerException(this.workload);

  final CpuWorkload workload;

  @override
  String toString() =>
      '${workload.label} returned a wrong result. '
      'This can point to a processor or memory fault.';
}

class ComputeBenchmark {
  const ComputeBenchmark();

  /// Runs per second for each sample, added up across [workers] isolates.
  Future<List<double>> measureCpu(
    CpuWorkload workload,
    CancelToken token, {
    required int workers,
  }) async {
    final streams = [
      for (var i = 0; i < math.min(workers, BenchmarkConfig.maxWorkers); i++)
        StreamIterator(runWorker(_cpuEntry(workload), token)),
    ];
    try {
      // Every worker prepares its input first, then all are released together.
      final gates = <SendPort>[];
      for (final stream in streams) {
        gates.add(await _next(stream, workload) as SendPort);
      }
      for (final gate in gates) {
        gate.send(null);
      }
      final totals = List<double>.filled(BenchmarkConfig.samplesPerWorkload, 0);
      for (final stream in streams) {
        final samples = await _next(stream, workload) as List<double>;
        for (var i = 0; i < totals.length; i++) {
          totals[i] += samples[i];
        }
      }
      return totals;
    } finally {
      for (final stream in streams) {
        unawaited(stream.cancel());
      }
    }
  }

  static Future<Object> _next(
    StreamIterator<Object?> stream,
    CpuWorkload workload,
  ) async {
    if (!await stream.moveNext() || stream.current == null) {
      throw WrongAnswerException(workload);
    }
    return stream.current!;
  }

  static void Function(SendPort) _cpuEntry(CpuWorkload workload) =>
      (results) => _measureCpuWorker(results, workload);

  static Future<void> _measureCpuWorker(
    SendPort results,
    CpuWorkload workload,
  ) async {
    final expected = BenchmarkConfig.checksums[workload];
    if (workload.runOnce() != expected) {
      results.send(null);
      return;
    }
    final gate = ReceivePort();
    results.send(gate.sendPort);
    await gate.first;

    // One unrecorded sample lets the clock speed ramp up.
    _sampleRate(workload, expected!);
    final samples = <double>[];
    for (var i = 0; i < BenchmarkConfig.samplesPerWorkload; i++) {
      final rate = _sampleRate(workload, expected);
      if (rate == null) {
        results.send(null);
        return;
      }
      samples.add(rate);
    }
    results.send(samples);
  }

  static double? _sampleRate(CpuWorkload workload, int expected) {
    final limit = BenchmarkConfig.sampleDuration.inMicroseconds;
    final watch = Stopwatch()..start();
    var runs = 0;
    do {
      if (workload.runOnce() != expected) return null;
      runs++;
    } while (watch.elapsedMicroseconds < limit);
    return runs * Duration.microsecondsPerSecond / watch.elapsedMicroseconds;
  }

  Future<MemorySamples> measureMemory(CancelToken token) async =>
      await runWorker(_measureMemoryWorker, token).first as MemorySamples;

  static void _measureMemoryWorker(SendPort results) {
    final copy = MemoryCopy(BenchmarkConfig.memoryCopyBytes)..run();
    final copySamples = <double>[];
    for (var i = 0; i < BenchmarkConfig.memorySamples; i++) {
      final watch = Stopwatch()..start();
      const runs = 4;
      for (var run = 0; run < runs; run++) {
        copy.run();
      }
      // Bytes per microsecond / 1000 is gigabytes per second.
      copySamples.add(
        copy.bytesPerRun * runs / watch.elapsedMicroseconds / 1000,
      );
    }

    final chase = PointerChase(BenchmarkConfig.memoryChaseBytes);
    chase.run(chase.chainLength);
    final latencySamples = <double>[];
    var sink = 0;
    for (var i = 0; i < BenchmarkConfig.memorySamples; i++) {
      final watch = Stopwatch()..start();
      sink ^= chase.run(chase.chainLength);
      latencySamples.add(watch.elapsedMicroseconds * 1000 / chase.chainLength);
    }
    results.send(MemorySamples(copySamples, latencySamples, sink));
  }

  /// Keeps the processor busy and reports completed runs per second once per
  /// loop.
  Stream<double> runSustained(
    Duration length,
    CancelToken token, {
    required int workers,
  }) async* {
    final loops =
        length.inMicroseconds ~/ BenchmarkConfig.sustainedLoop.inMicroseconds;
    var completed = 0;
    Object? failure;
    final work = CancelToken();
    final subscriptions = [
      for (var i = 0; i < math.min(workers, BenchmarkConfig.maxWorkers); i++)
        runWorker(_sustainedWorker, work).listen(
          (runs) => completed += runs! as int,
          onError: (Object error) => failure ??= error,
        ),
    ];
    try {
      for (var loop = 0; loop < loops; loop++) {
        final before = completed;
        final watch = Stopwatch()..start();
        await token.pause(BenchmarkConfig.sustainedLoop);
        if (failure != null) throw failure!;
        yield (completed - before) * 1000 / watch.elapsedMilliseconds;
      }
    } finally {
      work.cancel();
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
    }
  }

  static Future<void> _sustainedWorker(SendPort results) async {
    while (true) {
      final watch = Stopwatch()..start();
      var runs = 0;
      while (watch.elapsed < BenchmarkConfig.sustainedTurn) {
        CpuWorkload.hashing.runOnce();
        CpuWorkload.physics.runOnce();
        runs++;
      }
      results.send(runs);
      // Never shorten this to zero: a zero wait resumes at once, so the worker
      // never goes idle and the screen never gets its turn.
      await Future<void>.delayed(BenchmarkConfig.sustainedRest);
    }
  }
}

class MemorySamples {
  const MemorySamples(this.copyGbPerSecond, this.latencyNanoseconds, this.sink);

  final List<double> copyGbPerSecond;
  final List<double> latencyNanoseconds;

  /// Returned so the compiler cannot remove the reads it depends on.
  final int sink;
}
