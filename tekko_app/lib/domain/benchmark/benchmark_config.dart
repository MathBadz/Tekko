// Every tunable number in the benchmark. Changing a size, a workload, or a
// reference value makes old scores incomparable, so bump `version` with it.

import 'cpu_workloads.dart';

abstract final class BenchmarkConfig {
  static const version = 1;

  /// A phone that matches every reference value scores this in each category.
  static const referenceScore = 1000.0;

  static const samplesPerWorkload = 5;
  static const sampleDuration = Duration(milliseconds: 200);

  /// Rest between workloads so heat from one does not lower the next.
  static const restBetweenWorkloads = Duration(milliseconds: 1200);

  /// Above this, the report warns that results are unsteady.
  static const unsteadyVariationPercent = 8.0;
  static const lowBatteryPercent = 20;

  static const memoryCopyBytes = 64 * 1024 * 1024;
  static const memoryChaseBytes = 32 * 1024 * 1024;
  static const memorySamples = 5;

  static const storageFileBytes = 128 * 1024 * 1024;
  static const storageBlockBytes = 1024 * 1024;
  static const storagePageBytes = 4096;
  static const storageSamples = 3;
  static const storageRandomReads = 1500;
  static const storageSyncedWrites = 120;

  /// Leaves the phone usable after the test file is written.
  static const storageFreeSpaceNeeded = 512 * 1024 * 1024;

  static const renderingDuration = Duration(seconds: 6);
  static const renderingWarmUp = Duration(seconds: 1);

  /// Rendering frames are split into this many groups to judge repeatability.
  static const renderingSamples = 5;
  static const renderingPercentile = 0.9;

  /// The runtime runs at most this many isolates at once. Extra workers would
  /// wait for a place instead of working side by side.
  static const maxWorkers = 8;

  /// A heat test worker reports and rests after each turn. The rest is what
  /// lets the screen run while every place is taken.
  static const sustainedTurn = Duration(milliseconds: 100);
  static const sustainedRest = Duration(milliseconds: 1);

  static const sustainedLoop = Duration(seconds: 10);
  static const sustainedChoices = [
    Duration(minutes: 3),
    Duration(minutes: 10),
    Duration(minutes: 20),
  ];

  /// Guidance for wording the result, not an industry standard.
  static const steadyStabilityPercent = 90.0;
  static const acceptableStabilityPercent = 75.0;

  /// Android refuses headroom readings requested more often than this.
  static const thermalPollInterval = Duration(seconds: 11);

  /// Runs per second on the reference machine, release (AOT) build.
  /// How these were measured: docs/BENCHMARK_METHODOLOGY.md.
  static const singleCoreReference = <CpuWorkload, double>{
    CpuWorkload.hashing: 850,
    CpuWorkload.compression: 175,
    CpuWorkload.routing: 700,
    CpuWorkload.textProcessing: 500,
    CpuWorkload.physics: 7000,
    CpuWorkload.matrix: 1450,
    CpuWorkload.imageBlur: 850,
  };

  /// Multi-core scores are normalised against this many reference cores.
  static const multiCoreReferenceCores = 8;

  /// The one correct answer for each workload.
  static const checksums = <CpuWorkload, int>{
    CpuWorkload.hashing: 2898896952,
    CpuWorkload.compression: 66893755,
    CpuWorkload.routing: 573,
    CpuWorkload.textProcessing: 43840200,
    CpuWorkload.physics: 61323,
    CpuWorkload.matrix: 3108863,
    CpuWorkload.imageBlur: 61666,
  };

  static const memoryCopyReferenceGbPerSecond = 8.0;
  static const memoryLatencyReferenceNanoseconds = 200.0;
  static const sequentialReadReferenceMbPerSecond = 1500.0;
  static const sequentialWriteReferenceMbPerSecond = 500.0;
  static const randomReadReferenceIops = 10000.0;
  static const syncedWriteReferenceIops = 500.0;
  static const frameCostReferenceMilliseconds = 8.0;
}
