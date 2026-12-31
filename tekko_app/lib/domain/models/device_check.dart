// One session with a phone: its test results and benchmarks.

import '../benchmark/benchmark_report.dart';
import 'check_mode.dart';
import 'hardware_test.dart';
import 'test_result.dart';

class DeviceCheck {
  const DeviceCheck({
    required this.id,
    required this.startedAt,
    required this.deviceName,
    required this.osLabel,
    this.jobReference = '',
    this.mode,
    this.results = const {},
    this.benchmark,
    this.sustained,
  });

  factory DeviceCheck.fromJson(Map<String, Object?> json) {
    final results = {
      for (final entry in json['results'] as List? ?? const [])
        if (TestResult.fromJson((entry as Map).cast()) case final result?)
          result.test: result,
    };
    return DeviceCheck(
      id: json['id']! as String,
      startedAt: DateTime.parse(json['startedAt']! as String),
      deviceName: json['deviceName']! as String,
      osLabel: json['osLabel']! as String,
      jobReference: json['jobReference'] as String? ?? '',
      // Checks saved before there was a choice ran every test.
      mode:
          CheckMode.values.asNameMap()[json['mode']] ??
          (results.isEmpty ? null : CheckMode.full),
      results: results,
      benchmark: switch (json['benchmark']) {
        final Map<Object?, Object?> map => BenchmarkReport.fromJson(map.cast()),
        _ => null,
      },
      sustained: switch (json['sustained']) {
        final Map<Object?, Object?> map => SustainedReport.fromJson(map.cast()),
        _ => null,
      },
    );
  }

  final String id;
  final DateTime startedAt;
  final String deviceName;
  final String osLabel;
  final String jobReference;

  /// Null until the technician picks what to check.
  final CheckMode? mode;
  final Map<HardwareTest, TestResult> results;
  final BenchmarkReport? benchmark;
  final SustainedReport? sustained;

  bool get isEmpty => results.isEmpty && benchmark == null && sustained == null;

  int count(TestOutcome outcome) =>
      results.values.where((result) => result.outcome == outcome).length;

  /// The tests this check asks for.
  List<HardwareTest> get planned => mode?.tests ?? HardwareTest.values;

  /// Planned tests with a verdict.
  int get done => planned.where(results.containsKey).length;

  int get remaining => planned.length - done;

  /// The part a guided check opens next.
  HardwareTest? get next => (mode?.isGuided ?? false)
      ? planned.where((test) => !results.containsKey(test)).firstOrNull
      : null;

  /// How a number of failed tests is written.
  static String faultCount(int count) =>
      count == 1 ? '1 fault' : '$count faults';

  /// Planned tests still without a pass or a fail, skipped ones included.
  int get untested => remaining + count(TestOutcome.skipped);

  /// Everything asked for has been tested and has passed.
  bool get isClear =>
      results.isNotEmpty && untested == 0 && count(TestOutcome.failed) == 0;

  /// One plain sentence that sums up the hardware tests.
  String get headline {
    final failed = count(TestOutcome.failed);
    if (results.isEmpty) return 'No tests run yet';
    if (failed > 0) return '${faultCount(failed)} found';
    if (untested > 0) return 'No faults so far, $untested not tested';
    return mode == CheckMode.basic
        ? 'All basic tests passed'
        : 'All tests passed';
  }

  DeviceCheck copyWith({
    String? jobReference,
    CheckMode? mode,
    Map<HardwareTest, TestResult>? results,
    BenchmarkReport? benchmark,
    SustainedReport? sustained,
  }) => DeviceCheck(
    id: id,
    startedAt: startedAt,
    deviceName: deviceName,
    osLabel: osLabel,
    jobReference: jobReference ?? this.jobReference,
    mode: mode ?? this.mode,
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
    'mode': mode?.name,
    'results': [for (final result in results.values) result.toJson()],
    'benchmark': benchmark?.toJson(),
    'sustained': sustained?.toJson(),
  };
}
