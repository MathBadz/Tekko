// Holds the current phone check and the history, saved as one JSON file.

import 'package:flutter/foundation.dart';

import '../../domain/benchmark/benchmark_report.dart';
import '../../domain/models/check_mode.dart';
import '../../domain/models/device_check.dart';
import '../../domain/models/device_info.dart';
import '../../domain/models/hardware_test.dart';
import '../../domain/models/test_result.dart';
import '../services/json_file.dart';

class CheckRepository extends ChangeNotifier {
  CheckRepository({required this.device, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _file = JsonFile(device.filesDirectory, 'checks.json') {
    _current = _newCheck();
  }

  static const _maxHistory = 50;

  final DeviceInfo device;
  final DateTime Function() _clock;
  final JsonFile _file;
  late DeviceCheck _current;
  List<DeviceCheck> _history = const [];

  DeviceCheck get current => _current;

  /// Finished checks, newest first.
  List<DeviceCheck> get history => _history;

  Future<void> load() async {
    await _file.read((json) {
      _current = DeviceCheck.fromJson((json['current'] as Map).cast());
      _history = [
        for (final check in json['history'] as List)
          DeviceCheck.fromJson((check as Map).cast()),
      ];
    });
    notifyListeners();
  }

  void recordResult(TestResult result) => _update(
    _current.copyWith(results: {..._current.results, result.test: result}),
  );

  void record(
    HardwareTest test,
    TestOutcome outcome, [
    Map<String, String> measurements = const {},
  ]) => recordResult(
    TestResult(
      test: test,
      outcome: outcome,
      recordedAt: _clock(),
      measurements: measurements,
    ),
  );

  void recordBenchmark(BenchmarkReport report) =>
      _update(_current.copyWith(benchmark: report));

  void recordSustained(SustainedReport report) =>
      _update(_current.copyWith(sustained: report));

  void setMode(CheckMode mode) => _update(_current.copyWith(mode: mode));

  void setJobReference(String reference) =>
      _update(_current.copyWith(jobReference: reference.trim()));

  /// Moves the current check to the history and starts an empty one.
  void startNewCheck() {
    if (!_current.isEmpty) {
      _history = [_current, ..._history].take(_maxHistory).toList();
    }
    _update(_newCheck());
  }

  /// Forgets every finished check. The one under way stays.
  void clearHistory() {
    _history = const [];
    _update(_current);
  }

  DeviceCheck _newCheck() {
    final now = _clock();
    return DeviceCheck(
      id: now.microsecondsSinceEpoch.toString(),
      startedAt: now,
      deviceName: device.displayName,
      osLabel: device.osLabel,
    );
  }

  void _update(DeviceCheck check) {
    _current = check;
    notifyListeners();
    _file.write({
      'current': _current.toJson(),
      'history': [for (final check in _history) check.toJson()],
    });
  }

  /// Completes once every change so far is on disk.
  @visibleForTesting
  Future<void> flush() => _file.flush();
}
