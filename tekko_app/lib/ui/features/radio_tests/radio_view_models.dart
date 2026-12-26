// Live readings for the SIM, GPS, and NFC tests.

import '../../../data/services/platform_service.dart';
import '../../../domain/models/radios.dart';
import '../../core/watch_view_model.dart';

class SimViewModel extends WatchViewModel<SimStatus> {
  SimViewModel(super.platform);

  @override
  Future<SimStatus> read() => platform.simStatus();
}

class GpsViewModel extends WatchViewModel<GpsStatus> {
  GpsViewModel(super.platform);

  @override
  Future<bool> open() async {
    const reason = 'Android needs precise location to use the GPS receiver.';
    if (!await ensurePermission(AppPermission.location, reason)) return false;
    await platform.watchGps();
    return true;
  }

  @override
  Future<GpsStatus> read() => platform.gpsStatus();

  @override
  Future<void> close() => platform.stopGps();
}

class NfcViewModel extends WatchViewModel<NfcStatus> {
  NfcViewModel(super.platform);

  @override
  Future<bool> open() async {
    await platform.watchNfc();
    return true;
  }

  @override
  Future<NfcStatus> read() => platform.nfcStatus();

  @override
  Future<void> close() => platform.stopNfc();
}
