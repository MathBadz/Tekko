// Live Wi-Fi and Bluetooth readings.

import 'dart:async';

import '../../../data/services/latency_service.dart';
import '../../../data/services/platform_service.dart';
import '../../../domain/models/wireless.dart';
import '../../core/hardware_view_model.dart';

class WifiViewModel extends HardwareViewModel {
  WifiViewModel(super.platform, this._latency);

  static const _refreshInterval = Duration(seconds: 2);

  final LatencyService _latency;
  Timer? _timer;
  WifiStatus? _status;
  LatencyReading? _router;
  LatencyReading? _internet;
  List<WifiNetwork>? _networks;
  bool _isMeasuring = false;
  bool _isScanning = false;

  WifiStatus? get status => _status;
  LatencyReading? get router => _router;
  LatencyReading? get internet => _internet;
  List<WifiNetwork>? get networks => _networks;
  bool get isMeasuring => _isMeasuring;
  bool get isScanning => _isScanning;

  Future<void> start() async {
    // The rest of the test still works if this is refused; only the network
    // name and the scan need it, so a refusal is not reported as a problem.
    await guard(() => platform.requestPermission(AppPermission.location));
    await _refresh();
    if (isDisposed) return;
    _timer = Timer.periodic(_refreshInterval, (_) => _refresh());
    await measureLatency();
  }

  Future<void> _refresh() async {
    try {
      _status = await platform.wifiStatus();
      notifyListeners();
    } on HardwareUnavailable {
      _timer?.cancel();
      await guard(() async => _status = await platform.wifiStatus());
    }
  }

  Future<void> measureLatency() async {
    if (_isMeasuring || _status?.isConnected != true) return;
    _isMeasuring = true;
    notifyListeners();
    final gateway = _status?.gateway;
    bool isCancelled() => isDisposed;
    _router = gateway == null
        ? null
        : await _latency.measureRouter(gateway, isCancelled: isCancelled);
    if (isDisposed) return;
    notifyListeners();
    _internet = await _latency.measureInternet(isCancelled: isCancelled);
    _isMeasuring = false;
    notifyListeners();
  }

  Future<void> scan() => guard(() async {
    const reason = 'Android needs location access to list nearby networks.';
    if (!await ensurePermission(AppPermission.location, reason)) return;
    _isScanning = true;
    notifyListeners();
    try {
      _networks = await platform.scanWifi()
        ..sort((a, b) => b.signalDbm.compareTo(a.signalDbm));
    } finally {
      _isScanning = false;
    }
  });

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class BluetoothViewModel extends HardwareViewModel {
  BluetoothViewModel(super.platform);

  static const scanFor = Duration(seconds: 12);
  static const _pollInterval = Duration(milliseconds: 700);

  BluetoothStatus? _status;
  List<BluetoothDevice> _devices = const [];
  bool _isScanning = false;
  bool _hasScanned = false;

  BluetoothStatus? get status => _status;
  List<BluetoothDevice> get devices => _devices;
  bool get isScanning => _isScanning;
  bool get hasScanned => _hasScanned;

  Future<void> scan() => guard(() async {
    const reason = 'Tekko needs Bluetooth access to look for nearby devices.';
    if (!await ensurePermission(AppPermission.bluetooth, reason)) return;
    _status = await platform.bluetoothStatus();
    if (!_status!.isSupported) {
      throw const HardwareUnavailable('No Bluetooth radio was found.');
    }
    await platform.startBluetoothScan();
    _isScanning = true;
    _devices = const [];
    notifyListeners();
    try {
      final watch = Stopwatch()..start();
      while (watch.elapsed < scanFor && !isDisposed) {
        await Future<void>.delayed(_pollInterval);
        _devices = await platform.bluetoothDevices()
          ..sort((a, b) => b.signalDbm.compareTo(a.signalDbm));
        notifyListeners();
      }
      _hasScanned = true;
    } finally {
      _isScanning = false;
      await platform.stopBluetoothScan();
    }
  });
}
