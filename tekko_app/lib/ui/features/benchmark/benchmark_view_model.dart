// Runs the benchmark suite in order and turns samples into a report.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/check_repository.dart';
import '../../../data/services/compute_benchmark.dart';
import '../../../data/services/isolate_worker.dart';
import '../../../data/services/platform_service.dart';
import '../../../data/services/storage_benchmark.dart';
import '../../../data/services/uncached_file.dart';
import '../../../domain/benchmark/benchmark_config.dart';
import '../../../domain/benchmark/benchmark_report.dart';
import '../../../domain/benchmark/cpu_workloads.dart';
import '../../../domain/benchmark/rendering_score.dart';
import '../../../domain/models/device_info.dart';
import '../../core/hardware_view_model.dart';

class BenchmarkViewModel extends HardwareViewModel {
  BenchmarkViewModel(
    super.platform, {
    required this.checks,
    required this.compute,
    required this.storage,
  });

  static const _cpuSteps = 2;
  static const _otherSteps = 3;

  /// Naming more than this makes the warning too long to read.
  static const _mostNamedReadings = 3;

  static final _totalSteps =
      CpuWorkload.values.length * _cpuSteps + _otherSteps;

  final CheckRepository checks;
  final ComputeBenchmark compute;
  final StorageBenchmark storage;

  DeviceConditions? _conditions;
  BenchmarkCategory? _category;
  String _step = '';
  int _completedSteps = 0;
  CancelToken? _token;
  Completer<List<double>>? _frames;
  Map<BenchmarkCategory, List<MetricReading>> _readings = const {};

  DeviceConditions? get conditions => _conditions;
  bool get isRunning => _token != null;

  /// The part being measured, or null when nothing is running.
  BenchmarkCategory? get category => _category;
  String get step => _step;
  double get progress => _completedSteps / _totalSteps;

  /// True while the screen must show the rendering scene.
  bool get needsRenderingScene => _frames != null;
  BenchmarkReport? get report => checks.current.benchmark;

  int? liveScore(BenchmarkCategory category) => BenchmarkReport(
    version: BenchmarkConfig.version,
    recordedAt: DateTime.now(),
    readings: _readings,
  ).categoryScore(category);

  Future<void> loadConditions() =>
      guard(() async => _conditions = await platform.conditions());

  /// Things that would make the result misleading, in words for the user.
  List<String> get cautions => describeCautions(
    _conditions,
    isEmulator: checks.device.isEmulator,
    isReleaseBuild: kReleaseMode,
  );

  void completeRendering(List<double> frameCosts) {
    if (!(_frames?.isCompleted ?? true)) _frames!.complete(frameCosts);
  }

  void cancel() => _token?.cancel();

  Future<void> run() async {
    if (isRunning) return;
    final token = _token = CancelToken();
    _readings = {};
    _completedSteps = 0;
    await guard(() async {
      try {
        _conditions = await platform.conditions();
        _requireFreeStorage();
        final cautions = this.cautions;
        await platform.keepAwake(enabled: true);
        await _measureCpu(BenchmarkCategory.singleCore, 1, token);
        await _measureCpu(
          BenchmarkCategory.multiCore,
          checks.device.cores,
          token,
        );
        await _measureMemory(token);
        await _measureStorage(token);
        await _measureRendering(token);
        checks.recordBenchmark(
          BenchmarkReport(
            version: BenchmarkConfig.version,
            recordedAt: DateTime.now(),
            readings: _readings,
            warnings: [...cautions, ..._steadinessWarning()],
          ),
        );
      } on BenchmarkCancelled {
        // The user asked to stop; there is nothing to report.
      } on WrongAnswerException catch (error) {
        throw HardwareUnavailable('$error');
      } on StorageException catch (error) {
        throw HardwareUnavailable(error.message);
      } finally {
        _token = null;
        _category = null;
        _frames = null;
        await platform.keepAwake(enabled: false);
      }
    });
  }

  /// Checked before anything runs, so a full phone does not waste a whole run.
  void _requireFreeStorage() {
    final free = _conditions?.storageFreeBytes;
    if (free != null && free < BenchmarkConfig.storageFreeSpaceNeeded) {
      const megabytes = BenchmarkConfig.storageFreeSpaceNeeded ~/ (1024 * 1024);
      throw const HardwareUnavailable(
        'The storage test needs $megabytes MB of '
        'free space. Delete something, then try again.',
      );
    }
  }

  void _begin(BenchmarkCategory category, String step) {
    _category = category;
    _step = step;
    notifyListeners();
  }

  void _complete(BenchmarkCategory category, List<MetricReading> readings) {
    _readings = {
      ..._readings,
      category: [...?_readings[category], ...readings],
    };
    _completedSteps++;
    notifyListeners();
  }

  Future<void> _measureCpu(
    BenchmarkCategory category,
    int workers,
    CancelToken token,
  ) async {
    final referenceCores = category == BenchmarkCategory.multiCore
        ? BenchmarkConfig.multiCoreReferenceCores
        : 1;
    for (final workload in CpuWorkload.values) {
      _begin(category, workload.label);
      await token.pause(BenchmarkConfig.restBetweenWorkloads);
      final samples = await compute.measureCpu(
        workload,
        token,
        workers: workers,
      );
      _complete(category, [
        MetricReading.fromSamples(
          label: workload.label,
          samples: samples,
          unit: 'runs/s',
          reference:
              BenchmarkConfig.singleCoreReference[workload]! * referenceCores,
        ),
      ]);
    }
  }

  Future<void> _measureMemory(CancelToken token) async {
    _begin(BenchmarkCategory.memory, 'Copying and random access');
    await token.pause(BenchmarkConfig.restBetweenWorkloads);
    final samples = await compute.measureMemory(token);
    _complete(BenchmarkCategory.memory, [
      MetricReading.fromSamples(
        label: 'Copy speed',
        samples: samples.copyGbPerSecond,
        unit: 'GB/s',
        reference: BenchmarkConfig.memoryCopyReferenceGbPerSecond,
      ),
      MetricReading.fromSamples(
        label: 'Access delay',
        samples: samples.latencyNanoseconds,
        unit: 'ns',
        reference: BenchmarkConfig.memoryLatencyReferenceNanoseconds,
        lowerIsBetter: true,
      ),
    ]);
  }

  Future<void> _measureStorage(CancelToken token) async {
    _begin(BenchmarkCategory.storage, 'Reading and writing a test file');
    await token.pause(BenchmarkConfig.restBetweenWorkloads);
    final samples = await storage.measure(checks.device.cacheDirectory, token);
    _complete(BenchmarkCategory.storage, [
      MetricReading.fromSamples(
        label: 'Large file read',
        samples: samples.readMbPerSecond,
        unit: 'MB/s',
        reference: BenchmarkConfig.sequentialReadReferenceMbPerSecond,
      ),
      MetricReading.fromSamples(
        label: 'Large file write',
        samples: samples.writeMbPerSecond,
        unit: 'MB/s',
        reference: BenchmarkConfig.sequentialWriteReferenceMbPerSecond,
      ),
      MetricReading.fromSamples(
        label: 'Small random reads',
        samples: samples.randomReadIops,
        unit: 'per s',
        reference: BenchmarkConfig.randomReadReferenceIops,
      ),
      MetricReading.fromSamples(
        label: 'Small saved writes',
        samples: samples.syncedWriteIops,
        unit: 'per s',
        reference: BenchmarkConfig.syncedWriteReferenceIops,
      ),
    ]);
  }

  Future<void> _measureRendering(CancelToken token) async {
    _begin(BenchmarkCategory.rendering, 'Drawing a moving scene');
    await token.pause(BenchmarkConfig.restBetweenWorkloads);
    final frames = _frames = Completer<List<double>>();
    notifyListeners();
    final costs = await Future.any([
      frames.future,
      // Longer than the scene needs, so this only fires on cancel or a stall.
      token
          .pause(BenchmarkConfig.renderingDuration * 4)
          .then((_) => const <double>[]),
    ]);
    _frames = null;
    if (costs.length < BenchmarkConfig.renderingSamples) {
      throw const HardwareUnavailable(
        'The phone drew too few frames to measure. Keep Tekko open and retry.',
      );
    }
    _complete(BenchmarkCategory.rendering, [scoreRendering(costs)]);
  }

  List<String> _steadinessWarning() {
    final unsteady = _readings.values
        .expand((metrics) => metrics)
        .where((metric) => metric.isUnsteady)
        .map((metric) => metric.label.toLowerCase())
        .toSet();
    if (unsteady.isEmpty) return const [];
    final subject = unsteady.length > _mostNamedReadings
        ? '${unsteady.length} readings were unsteady.'
        : 'Unsteady readings: ${unsteady.join(', ')}.';
    return ['$subject Close other apps, let the phone cool, and run again.'];
  }

  @override
  void dispose() {
    cancel();
    super.dispose();
  }
}

List<String> describeCautions(
  DeviceConditions? conditions, {
  required bool isEmulator,
  required bool isReleaseBuild,
}) {
  final battery = conditions?.batteryPercent;
  return [
    if (!isReleaseBuild)
      'This is a development build, so scores are far lower than normal.',
    if (isEmulator) 'This is an emulator. Scores do not describe a real phone.',
    if (conditions?.isLowPowerMode ?? false)
      'Low power mode is on and slows the processor.',
    if (battery != null &&
        battery < BenchmarkConfig.lowBatteryPercent &&
        !conditions!.isCharging)
      'Battery is at $battery%. Some phones slow down when it is low.',
    if (conditions?.isCharging ?? false)
      'The phone is charging, which adds heat.',
    if (conditions != null &&
        conditions.thermalLevel.index > ThermalLevel.normal.index)
      'The phone is already warm. Let it cool first.',
  ];
}
