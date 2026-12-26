// Reads the changing figures once a second and keeps the last minute of them.

import 'dart:async';

import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../../domain/models/battery.dart';
import '../../../domain/models/live_stats.dart';
import '../../core/hardware_view_model.dart';

class LiveSnapshot {
  const LiveSnapshot({
    required this.stats,
    required this.battery,
    this.downPerSecond,
    this.upPerSecond,
  });

  final LiveStats stats;
  final BatteryReading battery;

  /// Network bytes per second since the reading before.
  final double? downPerSecond;
  final double? upPerSecond;
}

class LiveViewModel extends HardwareViewModel {
  LiveViewModel(super.platform);

  final _history = <LiveSnapshot>[];
  Timer? _timer;
  bool _isReading = false;

  /// Oldest first.
  List<LiveSnapshot> get history => _history;
  LiveSnapshot? get latest => _history.isEmpty ? null : _history.last;

  Future<void> start() async {
    await refresh();
    resume();
  }

  void resume() {
    if (isDisposed || _timer != null) return;
    _timer = Timer.periodic(
      DiagnosticsConfig.liveRefresh,
      (_) => unawaited(refresh()),
    );
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> refresh() async {
    // A slow phone must not pile up requests.
    if (_isReading) return;
    _isReading = true;
    await guard(() async {
      try {
        final stats = await platform.liveStats();
        final battery = await platform.battery();
        final before = latest?.stats;
        final gap = before == null
            ? 0
            : stats.uptimeMillis - before.uptimeMillis;
        _history.add(
          LiveSnapshot(
            stats: stats,
            battery: battery,
            downPerSecond: bytesPerSecond(
              before?.receivedBytes,
              stats.receivedBytes,
              gap,
            ),
            upPerSecond: bytesPerSecond(
              before?.sentBytes,
              stats.sentBytes,
              gap,
            ),
          ),
        );
        if (_history.length > DiagnosticsConfig.liveHistory) {
          _history.removeAt(0);
        }
      } finally {
        _isReading = false;
      }
    });
  }

  @override
  void dispose() {
    pause();
    super.dispose();
  }
}
