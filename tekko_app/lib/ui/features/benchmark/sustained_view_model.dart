// Runs the heat test and watches temperature while it works.

import 'dart:async';

import '../../../data/repositories/check_repository.dart';
import '../../../data/services/compute_benchmark.dart';
import '../../../data/services/isolate_worker.dart';
import '../../../data/services/platform_service.dart';
import '../../../domain/benchmark/benchmark_config.dart';
import '../../../domain/benchmark/benchmark_report.dart';
import '../../../domain/models/device_info.dart';
import '../../core/hardware_view_model.dart';

class SustainedViewModel extends HardwareViewModel {
  SustainedViewModel(
    super.platform, {
    required this.checks,
    required this.compute,
  });

  final CheckRepository checks;
  final ComputeBenchmark compute;

  Duration _length = BenchmarkConfig.sustainedChoices.first;
  CancelToken? _token;
  List<double> _loops = const [];
  DeviceConditions? _conditions;
  Timer? _thermalTimer;

  Duration get length => _length;
  bool get isRunning => _token != null;
  DeviceConditions? get conditions => _conditions;
  SustainedReport? get saved => checks.current.sustained;

  /// The run in progress, or the last finished one.
  List<double> get loops => isRunning ? _loops : saved?.loops ?? const [];

  int get plannedLoops =>
      _length.inSeconds ~/ BenchmarkConfig.sustainedLoop.inSeconds;

  Duration get remaining =>
      BenchmarkConfig.sustainedLoop * (plannedLoops - _loops.length);

  void choose(Duration length) {
    _length = length;
    notifyListeners();
  }

  Future<void> run() async {
    if (isRunning) return;
    final token = _token = CancelToken();
    _loops = const [];
    _thermalTimer = Timer.periodic(
      BenchmarkConfig.thermalPollInterval,
      (_) => _readConditions(),
    );
    await guard(() async {
      try {
        await platform.keepAwake(enabled: true);
        await _readConditions();
        final results = compute.runSustained(
          _length,
          token,
          workers: checks.device.cores,
        );
        await for (final rate in results) {
          _loops = [..._loops, rate];
          notifyListeners();
        }
        checks.recordSustained(
          SustainedReport(recordedAt: DateTime.now(), loops: _loops),
        );
      } on BenchmarkCancelled {
        // Stopped by the user; a partial run is not comparable.
      } finally {
        _thermalTimer?.cancel();
        _token = null;
        await platform.keepAwake(enabled: false);
      }
    });
  }

  Future<void> _readConditions() async {
    try {
      _conditions = await platform.conditions();
      notifyListeners();
    } on HardwareUnavailable {
      _conditions = null; // Temperature is extra; the test goes on without it.
    }
  }

  void cancel() => _token?.cancel();

  @override
  void dispose() {
    _thermalTimer?.cancel();
    cancel();
    super.dispose();
  }
}

String describeStability(double percent) {
  if (percent >= BenchmarkConfig.steadyStabilityPercent) {
    return 'Holds its speed';
  }
  if (percent >= BenchmarkConfig.acceptableStabilityPercent) {
    return 'Slows down a little';
  }
  return 'Slows down a lot';
}
