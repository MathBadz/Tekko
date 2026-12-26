// The only door to native code. Method names must match PlatformBridge.kt and
// PlatformBridge.swift.

import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../domain/models/battery.dart';
import '../../domain/models/device_details.dart';
import '../../domain/models/device_info.dart';
import '../../domain/models/live_stats.dart';
import '../../domain/models/wireless.dart';

enum AppPermission { microphone, location, bluetooth }

enum PermissionState {
  granted,
  denied,

  /// The system will not ask again; the user has to open Settings.
  blocked;

  bool get isGranted => this == granted;
}

enum AudioRoute { speaker, earpiece }

/// The phone or its OS cannot do what was asked.
class HardwareUnavailable implements Exception {
  const HardwareUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

class Recording {
  const Recording(this.samples, this.sampleRate);

  final Int16List samples;
  final int sampleRate;
}

class PlatformService {
  const PlatformService([
    this._channel = const MethodChannel('tekko/platform'),
  ]);

  final MethodChannel _channel;

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw HardwareUnavailable(
        error.message ?? 'This phone could not run the test.',
      );
    } on MissingPluginException {
      throw const HardwareUnavailable('Not available on this platform.');
    }
  }

  Future<Map<Object?, Object?>> _callMap(String method) async =>
      await _call<Map<Object?, Object?>>(method) ?? const {};

  Future<List<Map<Object?, Object?>>> _callList(String method) async =>
      (await _call<List<Object?>>(method) ?? const []).cast();

  Future<DeviceInfo> deviceInfo() async =>
      DeviceInfo.fromMap(await _callMap('device.info'));

  Future<DeviceConditions> conditions() async =>
      DeviceConditions.fromMap(await _callMap('device.conditions'));

  Future<DeviceDetails> deviceDetails() async =>
      DeviceDetails.fromMap(await _callMap('device.details'));

  Future<BatteryReading> battery() async =>
      BatteryReading.fromMap(await _callMap('device.battery'));

  Future<LiveStats> liveStats() async =>
      LiveStats.fromMap(await _callMap('device.live'));

  Future<void> keepAwake({required bool enabled}) =>
      _call('device.keepAwake', enabled);

  Future<void> preferFastestDisplay({required bool enabled}) =>
      _call('device.preferFastestDisplay', enabled);

  /// Lets a full-screen test receive touches that start at the side edges.
  Future<void> claimScreenEdges({required bool enabled}) =>
      _call('device.claimScreenEdges', enabled);

  Future<void> vibrate(Duration duration) =>
      _call('device.vibrate', duration.inMilliseconds);

  Future<void> shareText(String text) => _call('device.share', text);

  Future<void> openSettings() => _call('device.openSettings');

  Future<PermissionState> requestPermission(AppPermission permission) async {
    final state = await _call<String>('permission.request', permission.name);
    return PermissionState.values.asNameMap()[state] ?? PermissionState.denied;
  }

  /// Completes when playback starts. [samples] are 16-bit.
  Future<void> playAudio(
    Int16List samples, {
    required int sampleRate,
    required int channels,
    AudioRoute route = AudioRoute.speaker,
  }) => _call('audio.play', {
    'samples': Uint8List.sublistView(samples),
    'sampleRate': sampleRate,
    'channels': channels,
    'route': route.name,
  });

  Future<void> stopAudio() => _call('audio.stop');

  Future<void> startRecording() => _call('audio.startRecording');

  /// Loudness of the last few milliseconds, in dB below full scale.
  Future<double> recordingLevel() async =>
      await _call<double>('audio.level') ?? double.negativeInfinity;

  Future<Recording> stopRecording() async {
    final map = await _callMap('audio.stopRecording');
    // Copied because Int16List needs an even offset, which a channel buffer
    // does not guarantee.
    final bytes = Uint8List.fromList(map['samples']! as Uint8List);
    return Recording(bytes.buffer.asInt16List(), map['sampleRate']! as int);
  }

  Future<WifiStatus> wifiStatus() async =>
      WifiStatus.fromMap(await _callMap('wifi.status'));

  Future<List<WifiNetwork>> scanWifi() async => [
    for (final map in await _callList('wifi.scan')) WifiNetwork.fromMap(map),
  ];

  Future<BluetoothStatus> bluetoothStatus() async =>
      BluetoothStatus.fromMap(await _callMap('bluetooth.status'));

  Future<void> startBluetoothScan() => _call('bluetooth.startScan');

  Future<void> stopBluetoothScan() => _call('bluetooth.stopScan');

  Future<List<BluetoothDevice>> bluetoothDevices() async => [
    for (final map in await _callList('bluetooth.devices'))
      BluetoothDevice.fromMap(map),
  ];
}
