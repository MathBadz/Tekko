// Turns a device check into the plain text a technician sends to a customer.

import 'benchmark/benchmark_report.dart';
import 'models/device_check.dart';
import 'models/hardware_test.dart';

/// [shopName] says who did the check, and is left out when empty.
String buildReportText(DeviceCheck check, {String shopName = ''}) {
  final buffer = StringBuffer()..writeln('Tekko phone check');
  if (shopName.isNotEmpty) buffer.writeln('Checked by $shopName');
  buffer.writeln('${check.deviceName}, ${check.osLabel}');
  if (check.jobReference.isNotEmpty) {
    buffer.writeln('Job: ${check.jobReference}');
  }
  if (check.mode case final mode?) {
    buffer.writeln('Check: ${mode.label}');
  }
  buffer
    ..writeln('Date: ${formatDateTime(check.startedAt)}')
    ..writeln('Result: ${check.headline}');

  for (final group in TestGroup.values) {
    buffer.writeln('\n${group.label}');
    for (final test in HardwareTest.inGroup(group)) {
      final result = check.results[test];
      buffer.writeln('  ${test.label}: ${result?.outcome.label ?? 'Not run'}');
      for (final reading
          in result?.measurements.entries ??
              const <MapEntry<String, String>>[]) {
        buffer.writeln('    ${reading.key}: ${reading.value}');
      }
    }
  }

  final benchmark = check.benchmark;
  if (benchmark != null) {
    buffer.writeln('\nBenchmark (version ${benchmark.version})');
    final overall = benchmark.overallScore;
    if (overall != null) buffer.writeln('  Overall: $overall');
    for (final category in BenchmarkCategory.values) {
      final score = benchmark.categoryScore(category);
      if (score != null) buffer.writeln('  ${category.label}: $score');
    }
    for (final warning in benchmark.warnings) {
      buffer.writeln('  Note: $warning');
    }
  }

  final stability = check.sustained?.stabilityPercent;
  if (stability != null) {
    buffer.writeln(
      '\nStability over ${check.sustained!.length.inMinutes} min: '
      '${stability.toStringAsFixed(0)}%',
    );
  }
  return buffer.toString().trimRight();
}

String formatDateTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}
