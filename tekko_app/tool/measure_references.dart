// Prints each workload's checksum and speed on this machine. Used to set the
// reference values in BenchmarkConfig. Compile it first; `dart run` uses the JIT.
//
//   dart compile exe tool/measure_references.dart -o measure_references.exe

import 'dart:io';

import 'package:tekko_app/domain/benchmark/benchmark_config.dart';
import 'package:tekko_app/domain/benchmark/cpu_workloads.dart';
import 'package:tekko_app/domain/benchmark/memory_workloads.dart';
import 'package:tekko_app/domain/benchmark/statistics.dart';

const _samples = 9;
const _sampleMicroseconds = 400000;

void main() {
  for (final workload in CpuWorkload.values) {
    final checksum = workload.runOnce();
    final rates = <double>[];
    for (var i = 0; i < _samples; i++) {
      final watch = Stopwatch()..start();
      var runs = 0;
      while (watch.elapsedMicroseconds < _sampleMicroseconds) {
        if (workload.runOnce() != checksum) exitCode = 1;
        runs++;
      }
      rates.add(runs * 1e6 / watch.elapsedMicroseconds);
    }
    _print(workload.name, rates, 'runs/s', 'checksum $checksum');
  }

  final copy = MemoryCopy(BenchmarkConfig.memoryCopyBytes)..run();
  _print('memoryCopy', [
    for (var i = 0; i < _samples; i++)
      copy.bytesPerRun / _time(copy.run).inMicroseconds / 1000,
  ], 'GB/s');

  final chase = PointerChase(BenchmarkConfig.memoryChaseBytes);
  _print('memoryLatency', [
    for (var i = 0; i < _samples; i++)
      _time(() => chase.run(chase.chainLength)).inMicroseconds *
          1000 /
          chase.chainLength,
  ], 'ns');
}

Duration _time(void Function() action) {
  final watch = Stopwatch()..start();
  action();
  return watch.elapsed;
}

void _print(
  String name,
  List<double> values,
  String unit, [
  String note = '',
]) => stdout.writeln(
  '${name.padRight(16)} ${median(values).toStringAsFixed(1)} '
  '$unit  ±${variationPercent(values).toStringAsFixed(1)}%  $note',
);
