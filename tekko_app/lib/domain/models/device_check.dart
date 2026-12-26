// One session with a phone: its test results and benchmarks.

import '../benchmark/benchmark_report.dart';
import 'hardware_test.dart';
import 'test_result.dart';

class DeviceCheck {
  const DeviceCheck({
    required this.id,
    required this.startedAt,
    required this.deviceName,
    required this.osLabel,
    this.jobReference = '',
    this.results = const {},
    this.benchmark,
    this.sustained,
  });

  factory DeviceCheck.fromJson(Map<String, Object?> json) => DeviceCheck(
    id: json['id']! as String,
    startedAt: DateTime.parse(json['startedAt']! as String),
    deviceName: json['deviceName']! as String,
    osLabel: json['osLabel']! as String,
    jobReference: json['jobReference'] as String? ?? '',
    results: {
      for (final entry in json['results'] as List? ?? const [])
        if (TestResult.fromJson((entry as Map).cast()) case final result?)
          result.test: result,
    },
    benchmark: switch (json['benchmark']) {
      final Map<Object?, Object?> map => BenchmarkReport.fromJson(map.cast()),
      _ => null,
    },
    sustained: switch (json['sustained']) {
      final Map<Object?, Object?> map => SustainedReport.fromJson(map.cast()),
      _ => null,
    },
  );

  final String id;
  final DateTime startedAt;
  final String deviceName;
  final String osLabel;
  final String jobReference;
  final Map<HardwareTest, TestResult> results;
  final BenchmarkReport? benchmark;
  final SustainedReport? sustained;

  bool get isEmpty => results.isEmpty && benchmark == null && sustained == null;

  int count(TestOutcome outcome) =>
      results.values.where((result) => result.outcome == outcome).length;

  int get remaining => HardwareTest.values.length - results.length;

  /// One plain sentence that sums up the hardware tests.
  String get headline {
    final failed = count(TestOutcome.failed);
    if (results.isEmpty) return 'No tests run yet';
    if (failed > 0) {
      return failed == 1 ? '1 fault found' : '$failed faults found';
    }
    final untested = remaining + count(TestOutcome.skipped);
    if (untested > 0) return 'No faults so far, $untested not tested';
    return 'All tests passed';
  }

  DeviceCheck copyWith({
    String? jobReference,
    Map<HardwareTest, TestResult>? results,
    BenchmarkReport? benchmark,
    SustainedReport? sustained,
  }) => DeviceCheck(
    id: id,
    startedAt: startedAt,
    deviceName: deviceName,
    osLabel: osLabel,
    jobReference: jobReference ?? this.jobReference,
    results: results ?? this.results,
    benchmark: benchmark ?? this.benchmark,
    sustained: sustained ?? this.sustained,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'deviceName': deviceName,
    'osLabel': osLabel,
    'jobReference': jobReference,
    'results': [for (final result in results.values) result.toJson()],
    'benchmark': benchmark?.toJson(),
    'sustained': sustained?.toJson(),
  };
}
