// Outcome of a single hardware test.

import 'hardware_test.dart';

enum TestOutcome {
  passed('Pass'),
  failed('Fail'),
  skipped('Skipped');

  const TestOutcome(this.label);

  final String label;
}

class TestResult {
  const TestResult({
    required this.test,
    required this.outcome,
    required this.recordedAt,
    this.measurements = const {},
  });

  final HardwareTest test;
  final TestOutcome outcome;
  final DateTime recordedAt;

  /// Readings worth keeping in the report, for example `Latency: 12 ms`.
  final Map<String, String> measurements;

  Map<String, Object?> toJson() => {
    'test': test.name,
    'outcome': outcome.name,
    'recordedAt': recordedAt.toIso8601String(),
    'measurements': measurements,
  };

  /// Returns null when the entry refers to a test this version does not have.
  static TestResult? fromJson(Map<String, Object?> json) {
    final test = HardwareTest.values.asNameMap()[json['test']];
    final outcome = TestOutcome.values.asNameMap()[json['outcome']];
    final recordedAt = DateTime.tryParse('${json['recordedAt']}');
    if (test == null || outcome == null || recordedAt == null) return null;
    final measurements = json['measurements'];
    return TestResult(
      test: test,
      outcome: outcome,
      recordedAt: recordedAt,
      measurements: measurements is Map
          ? measurements.map((key, value) => MapEntry('$key', '$value'))
          : const {},
    );
  }
}
