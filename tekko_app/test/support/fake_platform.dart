// A phone made of plain Dart, for tests that must not touch real hardware.

import 'dart:io';
import 'dart:typed_data';

import 'package:tekko_app/data/services/compute_benchmark.dart';
import 'package:tekko_app/data/services/isolate_worker.dart';
import 'package:tekko_app/data/services/latency_service.dart';
import 'package:tekko_app/data/services/platform_service.dart';
import 'package:tekko_app/domain/audio/tone_generator.dart';
import 'package:tekko_app/domain/models/battery.dart';
import 'package:tekko_app/domain/models/biometric.dart';
import 'package:tekko_app/domain/models/camera.dart';
import 'package:tekko_app/domain/models/device_details.dart';
import 'package:tekko_app/domain/models/device_info.dart';
import 'package:tekko_app/domain/models/live_stats.dart';
import 'package:tekko_app/domain/models/phone_button.dart';
import 'package:tekko_app/domain/models/radios.dart';
import 'package:tekko_app/domain/models/sensors.dart';
import 'package:tekko_app/domain/models/wireless.dart';

class FakeLatency implements LatencyService {
  const FakeLatency();

  @override
  Future<LatencyReading> measureInternet({
    required bool Function() isCancelled,
  }) async =>
      LatencyReading.fromSamples([18, 19, 17, 18, 22, 18, 17, 19, 18, 18]);

  @override
  Future<LatencyReading> measureRouter(
    String gateway, {
    required bool Function() isCancelled,
  }) async => LatencyReading.fromSamples([3, 2, 3, 3, 4, 3, 2, 3, 3, 3]);
}

/// Stands in for the processor load, which would otherwise start real workers.
class FakeCompute extends ComputeBenchmark {
  const FakeCompute();

  @override
  Stream<double> runSustained(
    Duration length,
    CancelToken token, {
    required int workers,
  }) async* {
    await token.pause(length);
    yield 1;
  }
}

/// A one-pixel picture, small enough to stand in for a photo.
final onePixelPng = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 10, 73, 68, 65, 84, //
  120, 156, 99, 0, 1, 0, 0, 5, 0, 1, 13, 10, 45, 180, 0, 0, 0, 0, 73, 69, //
  78, 68, 174, 66, 96, 130,
]);

/// A worn battery that drains and warms a little with every reading.
BatteryReading fakeBattery({
  int reading = 0,
  bool isPlugged = false,
  PowerSource cable = PowerSource.usb,
  BatteryHealth health = BatteryHealth.good,
}) => BatteryReading(
  percent: 76,
  isPlugged: isPlugged,
  source: isPlugged ? cable : null,
  chargeState: isPlugged ? ChargeState.charging : ChargeState.discharging,
  health: health,
  celsius: 29 + reading * 0.1,
  volts: reading == 0 ? 4.1 : 3.9,
  milliamps: 1000,
  chargeMah: 2660 - reading * 1.0,
  cycleCount: 412,
  designMah: 5000,
);

class FakePlatform implements PlatformService {
  FakePlatform({Directory? directory})
    : directory = directory ?? Directory.systemTemp.createTempSync('tekko');

  final Directory directory;
  final calls = <String>[];
  PermissionState permission = PermissionState.granted;

  /// When true, the microphone hears whatever the speaker plays.
  bool hearsSpeaker = true;
  String? sharedText;

  /// Addresses handed to other apps, and whether any app takes them.
  final openedLinks = <String>[];
  bool opensLinks = true;
  Int16List _played = Int16List(0);
  DateTime? _recordingStarted;
  DateTime? _playStarted;

  @override
  Future<DeviceInfo> deviceInfo() async => DeviceInfo(
    manufacturer: 'Google',
    model: 'Pixel 8',
    osName: 'Android',
    osVersion: '16',
    cores: 2,
    appVersion: '1.3.0',
    filesDirectory: directory.path,
    cacheDirectory: directory.path,
    ramBytes: 8000000000,
    storageTotalBytes: 128000000000,
    maxRefreshRate: 120,
  );

  @override
  Future<DeviceConditions> conditions() async => const DeviceConditions(
    batteryPercent: 76,
    thermalLevel: ThermalLevel.normal,
    batteryCelsius: 29.5,
    availableRamBytes: 3000000000,
    storageFreeBytes: 64000000000,
  );

  @override
  Future<DeviceDetails> deviceDetails() async => DeviceDetails.fromMap(const {
    'cpuCores': [
      {
        'maxKhz': 2000000,
        'currentKhz': 1800000,
        'implementer': 65,
        'part': 3333,
      },
      {
        'maxKhz': 2850000,
        'currentKhz': 2400000,
        'implementer': 65,
        'part': 3393,
      },
    ],
    'gpuName': 'Mali-G715',
    'screenWidth': 1080,
    'screenHeight': 2400,
    'xdpi': 420.0,
    'ydpi': 420.0,
    'refreshRates': [60.0, 120.0],
    'batteryVolts': 4.12,
    'batteryTechnology': 'Li-ion',
    'securityPatch': '2026-12-05',
    'uptimeSeconds': 93784,
    'sensors': [
      {'name': 'Accelerometer', 'maker': 'Bosch'},
    ],
  });

  bool isPlugged = false;
  PowerSource cable = PowerSource.usb;
  BatteryHealth batteryHealth = BatteryHealth.good;
  int _batteryReadings = 0;
  int _liveReadings = 0;

  @override
  Future<BatteryReading> battery() async => fakeBattery(
    reading: _batteryReadings++,
    isPlugged: isPlugged,
    cable: cable,
    health: batteryHealth,
  );

  @override
  Future<LiveStats> liveStats() async {
    final reading = _liveReadings++;
    return LiveStats.fromMap({
      'uptimeMillis': reading * 1000,
      'cpuCores': [
        {'maxKhz': 2000000, 'currentKhz': 1500000},
        {'maxKhz': 2850000},
      ],
      'totalRamBytes': 8000000000,
      'availableRamBytes': 3000000000,
      'receivedBytes': reading * 2000000,
      'sentBytes': reading * 50000,
      'thermalLevel': 'normal',
    });
  }

  @override
  Future<PermissionState> requestPermission(AppPermission permission) async {
    calls.add('permission.${permission.name}');
    return this.permission;
  }

  @override
  Future<void> playAudio(
    Int16List samples, {
    required int sampleRate,
    required int channels,
    AudioRoute route = AudioRoute.speaker,
  }) async {
    calls.add('play.${route.name}');
    _playStarted = DateTime.now();
    _played = samples;
  }

  @override
  Future<void> startRecording() async {
    calls.add('startRecording');
    _recordingStarted = DateTime.now();
  }

  @override
  Future<Recording> stopRecording() async {
    calls.add('stopRecording');
    final started = _recordingStarted!;
    int samplesFor(Duration time) =>
        time.inMicroseconds * toneSampleRate ~/ 1000000;
    final heard = Int16List(samplesFor(DateTime.now().difference(started)));
    if (hearsSpeaker && _playStarted != null) {
      final offset = samplesFor(_playStarted!.difference(started));
      for (var i = 0; i * 2 < _played.length; i++) {
        if (offset + i < heard.length) heard[offset + i] = _played[i * 2] ~/ 8;
      }
    }
    return Recording(heard, toneSampleRate);
  }

  @override
  Future<double> recordingLevel() async => -20;

  @override
  Future<WifiStatus> wifiStatus() async => const WifiStatus(
    isEnabled: true,
    isConnected: true,
    ssid: 'Bench 5G',
    signalDbm: -48,
    linkSpeedMbps: 866,
    frequencyMhz: 5180,
    standard: 'Wi-Fi 6',
    gateway: '192.168.1.1',
  );

  @override
  Future<List<WifiNetwork>> scanWifi() async => const [
    WifiNetwork(ssid: 'Cafe', signalDbm: -71, frequencyMhz: 2437),
    WifiNetwork(ssid: 'Bench 5G', signalDbm: -48, frequencyMhz: 5180),
  ].toList();

  @override
  Future<BluetoothStatus> bluetoothStatus() async => const BluetoothStatus(
    isSupported: true,
    isEnabled: true,
    pairedCount: 2,
    supports2M: true,
    supportsLongRange: false,
  );

  @override
  Future<List<BluetoothDevice>> bluetoothDevices() async => const [
    BluetoothDevice(id: 'b', signalDbm: -80),
    BluetoothDevice(id: 'a', signalDbm: -52, name: 'Earbuds'),
  ].toList();

  @override
  Future<void> shareText(String text) async => sharedText = text;

  @override
  Future<void> openLink(String link) async {
    if (!opensLinks) throw const HardwareUnavailable('No app can open that.');
    openedLinks.add(link);
  }

  @override
  Future<void> keepAwake({required bool enabled}) async =>
      calls.add('keepAwake.$enabled');

  @override
  Future<void> openSettings() async => calls.add('openSettings');

  @override
  Future<void> preferFastestDisplay({required bool enabled}) async {}

  @override
  Future<void> claimScreenEdges({required bool enabled}) async =>
      calls.add('claimScreenEdges.$enabled');

  @override
  Future<void> startBluetoothScan() async => calls.add('startScan');

  @override
  Future<void> stopBluetoothScan() async => calls.add('stopScan');

  @override
  Future<void> stopAudio() async => calls.add('stopAudio');

  @override
  Future<void> vibrate(Duration duration) async => calls.add('vibrate');

  @override
  Future<List<CameraSource>> cameras() async => const [
    CameraSource(id: '0', facing: CameraFacing.back),
    CameraSource(id: '1', facing: CameraFacing.front),
    CameraSource(id: '2', facing: CameraFacing.back),
  ];

  @override
  Future<CameraPreviewInfo> openCamera(String id) async {
    calls.add('openCamera.$id');
    return const CameraPreviewInfo(textureId: 1, aspectRatio: 0.75);
  }

  @override
  Future<CameraPhoto> takePhoto() async => CameraPhoto(
    bytes: onePixelPng,
    width: 4032,
    height: 3024,
    focus: FocusState.focused,
  );

  @override
  Future<void> closeCamera() async => calls.add('closeCamera');

  @override
  Future<void> setFlash({required bool enabled}) async =>
      calls.add('flash.$enabled');

  Set<PhoneButton> pressed = {};

  @override
  Future<void> watchButtons() async => calls.add('watchButtons');

  @override
  Future<Set<PhoneButton>> pressedButtons() async => {...pressed};

  @override
  Future<void> stopButtons() async => calls.add('stopButtons');

  int drops = 0;

  @override
  Future<void> watchCharger() async => calls.add('watchCharger');

  @override
  Future<int> chargerDrops() async => drops;

  @override
  Future<void> stopCharger() async => calls.add('stopCharger');

  Map<SensorKind, SensorTrace> traces = const {};

  @override
  Future<void> watchSensors(List<SensorKind> kinds) async =>
      calls.add('watchSensors.${kinds.map((kind) => kind.name).join('.')}');

  @override
  Future<Map<SensorKind, SensorTrace>> sensorTraces() async => traces;

  @override
  Future<void> stopSensors() async => calls.add('stopSensors');

  BiometricState? biometricState = BiometricState.ready;
  UnlockAttempt unlock = const UnlockAttempt(isAccepted: true);

  @override
  Future<BiometricStatus> biometricStatus() async => BiometricStatus(
    state: biometricState,
    hasFingerprint: true,
    hasFace: false,
  );

  @override
  Future<UnlockAttempt> tryBiometric() async => unlock;

  @override
  Future<void> cancelBiometric() async => calls.add('cancelBiometric');

  @override
  Future<void> openSecuritySettings() async =>
      calls.add('openSecuritySettings');

  SimStatus simReading = const SimStatus(
    slots: [SimState.ready, SimState.empty],
    carrier: 'Globe',
    network: 'Globe',
    signalLevel: 3,
    dbm: -87,
    isRoaming: false,
  );

  @override
  Future<SimStatus> simStatus() async => simReading;

  GpsStatus gpsReading = const GpsStatus(
    isEnabled: true,
    satellitesSeen: 18,
    satellitesUsed: 9,
    strongestSignal: 41,
    accuracyMeters: 4,
    secondsToFix: 12,
  );

  @override
  Future<void> watchGps() async => calls.add('watchGps');

  @override
  Future<GpsStatus> gpsStatus() async => gpsReading;

  @override
  Future<void> stopGps() async => calls.add('stopGps');

  NfcStatus nfcReading = const NfcStatus(isEnabled: true);

  @override
  Future<void> watchNfc() async => calls.add('watchNfc');

  @override
  Future<NfcStatus> nfcStatus() async => nfcReading;

  @override
  Future<void> stopNfc() async => calls.add('stopNfc');
}
