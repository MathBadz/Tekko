// Watches the sensors one test needs.

import '../../../domain/models/sensors.dart';
import '../../core/watch_view_model.dart';

class SensorViewModel extends WatchViewModel<Map<SensorKind, SensorTrace>> {
  SensorViewModel(super.platform, this.kinds);

  final List<SensorKind> kinds;

  @override
  Future<bool> open() async {
    await platform.watchSensors(kinds);
    return true;
  }

  @override
  Future<Map<SensorKind, SensorTrace>> read() => platform.sensorTraces();

  @override
  Future<void> close() => platform.stopSensors();
}
