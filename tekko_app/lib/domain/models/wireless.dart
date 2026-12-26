// Wi-Fi and Bluetooth readings.

enum SignalQuality {
  strong('Strong'),
  usable('Usable'),
  weak('Weak');

  const SignalQuality(this.label);

  final String label;

  static const _strongFromDbm = -60;
  static const _usableFromDbm = -72;

  static SignalQuality fromDbm(int dbm) {
    if (dbm >= _strongFromDbm) return strong;
    if (dbm >= _usableFromDbm) return usable;
    return weak;
  }
}

class WifiStatus {
  const WifiStatus({
    required this.isEnabled,
    required this.isConnected,
    this.ssid,
    this.signalDbm,
    this.linkSpeedMbps,
    this.frequencyMhz,
    this.standard,
    this.gateway,
    this.ipAddress,
  });

  factory WifiStatus.fromMap(Map<Object?, Object?> map) => WifiStatus(
    isEnabled: map['isEnabled'] as bool?,
    isConnected: map['isConnected'] as bool? ?? false,
    ssid: map['ssid'] as String?,
    signalDbm: map['signalDbm'] as int?,
    linkSpeedMbps: map['linkSpeedMbps'] as int?,
    frequencyMhz: map['frequencyMhz'] as int?,
    standard: map['standard'] as String?,
    gateway: map['gateway'] as String?,
    ipAddress: map['ipAddress'] as String?,
  );

  /// Null when the platform does not say.
  final bool? isEnabled;
  final bool isConnected;
  final String? ssid;
  final int? signalDbm;
  final int? linkSpeedMbps;
  final int? frequencyMhz;
  final String? standard;
  final String? gateway;
  final String? ipAddress;

  String? get band => frequencyMhz == null ? null : wifiBand(frequencyMhz!);
}

String wifiBand(int frequencyMhz) {
  if (frequencyMhz < 3000) return '2.4 GHz';
  if (frequencyMhz < 5925) return '5 GHz';
  return '6 GHz';
}

class WifiNetwork {
  const WifiNetwork({
    required this.ssid,
    required this.signalDbm,
    required this.frequencyMhz,
  });

  factory WifiNetwork.fromMap(Map<Object?, Object?> map) => WifiNetwork(
    ssid: map['ssid'] as String? ?? '',
    signalDbm: map['signalDbm']! as int,
    frequencyMhz: map['frequencyMhz']! as int,
  );

  final String ssid;
  final int signalDbm;
  final int frequencyMhz;
}

class BluetoothStatus {
  const BluetoothStatus({
    required this.isSupported,
    required this.isEnabled,
    this.pairedCount,
    this.supports2M,
    this.supportsLongRange,
  });

  factory BluetoothStatus.fromMap(Map<Object?, Object?> map) => BluetoothStatus(
    isSupported: map['isSupported'] as bool? ?? false,
    isEnabled: map['isEnabled'] as bool? ?? false,
    pairedCount: map['pairedCount'] as int?,
    supports2M: map['supports2M'] as bool?,
    supportsLongRange: map['supportsLongRange'] as bool?,
  );

  final bool isSupported;
  final bool isEnabled;
  final int? pairedCount;
  final bool? supports2M;
  final bool? supportsLongRange;
}

class BluetoothDevice {
  const BluetoothDevice({required this.id, required this.signalDbm, this.name});

  factory BluetoothDevice.fromMap(Map<Object?, Object?> map) => BluetoothDevice(
    id: map['id']! as String,
    signalDbm: map['signalDbm']! as int,
    name: map['name'] as String?,
  );

  final String id;
  final int signalDbm;
  final String? name;
}

/// Round-trip figures from a burst of connection attempts.
class LatencyReading {
  const LatencyReading({
    required this.sent,
    required this.received,
    this.medianMs,
    this.jitterMs,
  });

  factory LatencyReading.fromSamples(List<double?> samples) {
    final answered = samples.whereType<double>().toList();
    if (answered.isEmpty) {
      return LatencyReading(sent: samples.length, received: 0);
    }
    var totalChange = 0.0;
    for (var i = 1; i < answered.length; i++) {
      totalChange += (answered[i] - answered[i - 1]).abs();
    }
    final sorted = [...answered]..sort();
    final middle = sorted.length ~/ 2;
    return LatencyReading(
      sent: samples.length,
      received: answered.length,
      medianMs: sorted.length.isOdd
          ? sorted[middle]
          : (sorted[middle - 1] + sorted[middle]) / 2,
      jitterMs: answered.length < 2
          ? null
          : totalChange / (answered.length - 1),
    );
  }

  final int sent;
  final int received;
  final double? medianMs;
  final double? jitterMs;

  double get lossPercent => sent == 0 ? 0 : (sent - received) * 100 / sent;
}
