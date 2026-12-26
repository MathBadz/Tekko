// Keeps the battery readings current and runs the load test.

import 'dart:async';

import '../../../data/services/compute_benchmark.dart';
import '../../../data/services/isolate_worker.dart';
import '../../../domain/diagnostics/battery_load.dart';
import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../../domain/models/battery.dart';
import '../../core/hardware_view_model.dart';

class BatteryViewModel extends HardwareViewModel {
  BatteryViewModel(
    super.platform, {
    required this.compute,
    required this.workers,
  });

  final ComputeBenchmark compute;
  final int workers;

  Timer? _refresh;
  CancelToken? _token;
  BatteryReading? _reading;
  BatteryLoadResult? _result;
  Duration _elapsed = Duration.zero;
  String? _stoppedBecause;

  BatteryReading? get reading => _reading;
  BatteryLoadResult? get result => _result;
  bool get isRunning => _token != null;

  /// Why the last load test ended early.
  String? get stoppedBecause => _stoppedBecause;

  Duration get remaining => DiagnosticsConfig.batteryLoadLength - _elapsed;

  double get progress =>
      _elapsed.inMilliseconds /
      DiagnosticsConfig.batteryLoadLength.inMilliseconds;

  /// Why a load test cannot start now, or null when it can.
  String? get blocker {
    final reading = _reading;
    if (reading == null) return null;
    if (reading.isPlugged) return 'Unplug the charger to run the load test.';
    final percent = reading.percent;
    if (percent != null && percent < DiagnosticsConfig.batteryLoadMinPercent) {
      return 'Charge to ${DiagnosticsConfig.batteryLoadMinPercent}% or more '
          'to run the load test.';
    }
    if (_isTooHot(reading)) return 'The battery is hot. Let it cool first.';
    return null;
  }

  Future<void> start() async {
    await _read();
    if (isDisposed) return;
    _refresh = Timer.periodic(DiagnosticsConfig.batteryRefresh, (_) {
      // The load test takes its own readings.
      if (!isRunning) unawaited(_read());
    });
  }

  Future<void> _read() =>
      guard(() async => _reading = await platform.battery());

  Future<void> runLoad() async {
    if (isRunning) return;
    final token = _token = CancelToken();
    _result = null;
    _stoppedBecause = null;
    _elapsed = Duration.zero;
    notifyListeners();
    await guard(() async {
      // Separate, so the workers can be stopped when the test ends by itself.
      final work = CancelToken();
      token.onCancel(work.cancel);
      StreamSubscription<double>? load;
      try {
        await platform.keepAwake(enabled: true);
        final before = _reading = await platform.battery();
        if (blocker != null) return;

        var hasFailed = false;
        load = compute
            .runSustained(
              DiagnosticsConfig.batteryLoadLength,
              work,
              workers: workers,
            )
            .listen(
              null,
              onError: (Object error) =>
                  hasFailed = error is! BenchmarkCancelled,
            );

        final during = <BatteryReading>[];
        while (_elapsed < DiagnosticsConfig.batteryLoadLength) {
          await token.pause(DiagnosticsConfig.batteryRefresh);
          _elapsed += DiagnosticsConfig.batteryRefresh;
          final now = _reading = await platform.battery();
          if (hasFailed) {
            _stoppedBecause = 'The phone could not be kept busy.';
            return;
          }
          if (now.isPlugged) {
            _stoppedBecause = 'Charger plugged in, so the load test stopped.';
            return;
          }
          during.add(now);
          notifyListeners();
          if (_isTooHot(now)) {
            _stoppedBecause = 'Stopped early to keep the battery cool.';
            break;
          }
        }
        _result = summariseLoad(before, during, _elapsed);
      } on BenchmarkCancelled {
        // Stopped by the user or by leaving the screen.
      } finally {
        work.cancel();
        // The load reports that it was told to stop, which is not a fault.
        unawaited(
          load?.cancel().catchError(
            (Object _) {},
            test: (error) => error is BenchmarkCancelled,
          ),
        );
        _token = null;
        await platform.keepAwake(enabled: false);
      }
    });
  }

  void cancel() => _token?.cancel();

  bool _isTooHot(BatteryReading reading) => switch (reading.celsius) {
    final celsius? => celsius >= DiagnosticsConfig.batteryLoadMaxCelsius,
    null => false,
  };

  @override
  void dispose() {
    _refresh?.cancel();
    cancel();
    super.dispose();
  }
}
