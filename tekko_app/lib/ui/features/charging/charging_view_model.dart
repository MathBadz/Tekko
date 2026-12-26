// Watches the charger and counts how often power is lost while the plug is
// moved, which is how a loose or dirty port shows itself.

import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../../domain/models/battery.dart';
import '../../core/watch_view_model.dart';

class ChargingViewModel extends WatchViewModel<BatteryReading> {
  ChargingViewModel(super.platform);

  bool _sawCable = false;
  Duration? _wiggled;
  int? _drops;

  /// True once a cable has delivered power, so there is something to judge.
  bool get sawCable => _sawCable;
  bool get isWiggling => _wiggled != null;

  /// Times power was lost in the last wiggle check; null before the first.
  int? get drops => _drops;

  Duration get wiggleLeft =>
      DiagnosticsConfig.wiggleLength - (_wiggled ?? Duration.zero);

  double get wiggleProgress =>
      (_wiggled ?? Duration.zero).inMilliseconds /
      DiagnosticsConfig.wiggleLength.inMilliseconds;

  @override
  Future<BatteryReading> read() => platform.battery();

  @override
  void onReading(BatteryReading reading) {
    if (reading.hasCablePower) _sawCable = true;
  }

  Future<void> wiggle() async {
    if (isWiggling) return;
    _wiggled = Duration.zero;
    _drops = null;
    notifyListeners();
    await guard(() async {
      await platform.watchCharger();
      try {
        while (_wiggled! < DiagnosticsConfig.wiggleLength && !isDisposed) {
          await Future<void>.delayed(DiagnosticsConfig.watchRefresh);
          _wiggled = _wiggled! + DiagnosticsConfig.watchRefresh;
          _drops = await platform.chargerDrops();
          notifyListeners();
        }
      } finally {
        _wiggled = null;
        await platform.stopCharger();
      }
    });
  }
}
