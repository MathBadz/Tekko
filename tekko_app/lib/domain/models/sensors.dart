// What a proximity or motion sensor has reported since its test started.

import 'dart:math';

import '../diagnostics/diagnostics_config.dart';

enum SensorKind { proximity, accelerometer, gyroscope }

class SensorTrace {
  const SensorTrace({
    required this.maxRange,
    this.values,
    this.lowest,
    this.highest,
  });

  factory SensorTrace.fromMap(Map<Object?, Object?> map) {
    List<double>? numbers(Object? list) => (list as List?)
        ?.map((value) => (value as num).toDouble())
        .toList(growable: false);
    return SensorTrace(
      maxRange: (map['maxRange']! as num).toDouble(),
      values: numbers(map['values']),
      lowest: numbers(map['lowest']),
      highest: numbers(map['highest']),
    );
  }

  final double maxRange;

  /// The latest reading of each axis; null until the sensor first answers.
  final List<double>? values;
  final List<double>? lowest;
  final List<double>? highest;

  /// True when [axis] has gone past [limit] in either direction.
  bool hasPassed(int axis, double limit) {
    final low = lowest;
    final high = highest;
    if (low == null || high == null || axis >= low.length) return false;
    return max(low[axis].abs(), high[axis].abs()) >= limit;
  }

  // A proximity sensor reports a distance, and many only know near, sent as
  // zero, and far, sent as their whole range.
  double get _nearLimit => min(maxRange, DiagnosticsConfig.proximityNearCm);

  /// For a proximity sensor. Null before it first answers.
  bool? get isNear => values == null ? null : values!.first < _nearLimit;
  bool get hasBeenNear => lowest != null && lowest!.first < _nearLimit;
  bool get hasBeenFar => highest != null && highest!.first >= _nearLimit;
}
