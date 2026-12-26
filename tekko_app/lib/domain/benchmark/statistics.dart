// Small statistics helpers for repeated measurements.

import 'dart:math' as math;

double median(Iterable<double> values) {
  final sorted = values.toList()..sort();
  if (sorted.isEmpty) throw ArgumentError('median needs at least one value');
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

/// Nearest-rank percentile, with [fraction] between 0 and 1.
double percentile(Iterable<double> values, double fraction) {
  final sorted = values.toList()..sort();
  if (sorted.isEmpty) {
    throw ArgumentError('percentile needs at least one value');
  }
  final rank = (fraction * sorted.length).ceil().clamp(1, sorted.length);
  return sorted[rank - 1];
}

double geometricMean(Iterable<double> values) {
  if (values.isEmpty || values.any((value) => value <= 0)) {
    throw ArgumentError('geometricMean needs positive values');
  }
  final logs = values.map(math.log);
  return math.exp(logs.reduce((a, b) => a + b) / values.length);
}

/// Standard deviation as a percentage of the mean. Lower is more repeatable.
double variationPercent(Iterable<double> values) {
  if (values.length < 2) return 0;
  final mean = values.reduce((a, b) => a + b) / values.length;
  if (mean == 0) return 0;
  final squares = values.map((value) => (value - mean) * (value - mean));
  final variance = squares.reduce((a, b) => a + b) / (values.length - 1);
  return math.sqrt(variance) / mean * 100;
}
