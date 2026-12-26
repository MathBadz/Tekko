// Holds the current phone check and the history, saved as one JSON file.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../domain/benchmark/benchmark_report.dart';
import '../../domain/models/check_mode.dart';
import '../../domain/models/device_check.dart';
import '../../domain/models/device_info.dart';
import '../../domain/models/hardware_test.dart';
import '../../domain/models/test_result.dart';

class CheckRepository extends ChangeNotifier {
  CheckRepository({required this.device, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _current = _newCheck();
  }

  static const _fileName = 'checks.json';
  static const _maxHistory = 50;

  final DeviceInfo device;
  final DateTime Function() _clock;
  late DeviceCheck _current;
  List<DeviceCheck> _history = const [];
  Future<void> _pendingSave = Future.value();

  DeviceCheck get current => _current;

  /// Finished checks, newest first.
  List<DeviceCheck> get history => _history;

  File get _file =>
      File('${device.filesDirectory}${Platform.pathSeparator}$_fileName');

  Future<void> load() async {
    if (!_file.existsSync()) return;
    try {
      final json = jsonDecode(await _file.readAsString()) as Map;
      _current = DeviceCheck.fromJson((json['current'] as Map).cast());
      _history = [
        for (final check in json['history'] as List)
          DeviceCheck.fromJson((check as Map).cast()),
      ];
    } on Object catch (error) {
      // Keep the unreadable file for recovery instead of overwriting it.
      debugPrint('Could not read saved checks: $error');
      await _file.rename('${_file.path}.unreadable');
    }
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
    _pendingSave = _pendingSave.then((_) => _save());
  }

  Future<void> _save() async {
    try {
      final temporary = File('${_file.path}.tmp');
      await temporary.writeAsString(
        jsonEncode({
          'current': _current.toJson(),
          'history': [for (final check in _history) check.toJson()],
        }),
        flush: true,
      );
      // Renaming is atomic, so a crash cannot leave half a file.
      await temporary.rename(_file.path);
    } on FileSystemException catch (error) {
      debugPrint('Could not save checks: $error');
    }
  }

  /// Completes once every change so far is on disk.
  @visibleForTesting
  Future<void> flush() => _pendingSave;
}
