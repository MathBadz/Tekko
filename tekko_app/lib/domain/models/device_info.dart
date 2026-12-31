// Facts about the phone under test, as reported by the operating system.

class DeviceInfo {
  const DeviceInfo({
    required this.manufacturer,
    required this.model,
    required this.osName,
    required this.osVersion,
    required this.cores,
    required this.filesDirectory,
    required this.cacheDirectory,
    this.chip,
    this.ramBytes,
    this.storageTotalBytes,
    this.maxRefreshRate,
    this.isEmulator = false,
    this.appVersion,
  });

  factory DeviceInfo.fromMap(Map<Object?, Object?> map) => DeviceInfo(
    manufacturer: map['manufacturer'] as String? ?? '',
    model: map['model'] as String? ?? 'Unknown phone',
    osName: map['osName'] as String? ?? '',
    osVersion: map['osVersion'] as String? ?? '',
    cores: map['cores'] as int? ?? 1,
    filesDirectory: map['filesDirectory']! as String,
    cacheDirectory: map['cacheDirectory']! as String,
    chip: map['chip'] as String?,
    ramBytes: map['ramBytes'] as int?,
    storageTotalBytes: map['storageTotalBytes'] as int?,
    maxRefreshRate: (map['maxRefreshRate'] as num?)?.toDouble(),
    isEmulator: map['isEmulator'] as bool? ?? false,
    appVersion: map['appVersion'] as String?,
  );

  final String manufacturer;
  final String model;
  final String osName;
  final String osVersion;
  final int cores;
  final String filesDirectory;
  final String cacheDirectory;
  final String? chip;
  final int? ramBytes;
  final int? storageTotalBytes;
  final double? maxRefreshRate;
  final bool isEmulator;

  /// The version of Tekko itself.
  final String? appVersion;

  String get displayName {
    if (manufacturer.isEmpty ||
        model.toLowerCase().startsWith(manufacturer.toLowerCase())) {
      return model;
    }
    return '${manufacturer[0].toUpperCase()}${manufacturer.substring(1)} $model';
  }

  String get osLabel => '$osName $osVersion'.trim();
}

/// Conditions that change from minute to minute and affect a benchmark.
class DeviceConditions {
  const DeviceConditions({
    this.batteryPercent,
    this.isCharging = false,
    this.isLowPowerMode = false,
    this.batteryCelsius,
    this.storageFreeBytes,
    this.availableRamBytes,
    this.thermalLevel = ThermalLevel.unknown,
    this.thermalHeadroom,
  });

  factory DeviceConditions.fromMap(Map<Object?, Object?> map) {
    final headroom = (map['thermalHeadroom'] as num?)?.toDouble();
    return DeviceConditions(
      batteryPercent: map['batteryPercent'] as int?,
      isCharging: map['isCharging'] as bool? ?? false,
      isLowPowerMode: map['isLowPowerMode'] as bool? ?? false,
      batteryCelsius: (map['batteryCelsius'] as num?)?.toDouble(),
      storageFreeBytes: map['storageFreeBytes'] as int?,
      availableRamBytes: map['availableRamBytes'] as int?,
      thermalLevel:
          ThermalLevel.values.asNameMap()[map['thermalLevel']] ??
          ThermalLevel.unknown,
      // Android returns NaN or 0 when a phone has no headroom support.
      thermalHeadroom: headroom == null || headroom.isNaN || headroom <= 0
          ? null
          : headroom,
    );
  }

  final int? batteryPercent;
  final bool isCharging;
  final bool isLowPowerMode;
  final double? batteryCelsius;
  final int? storageFreeBytes;

  /// On iPhone, the memory this app may still use before it is closed.
  final int? availableRamBytes;
  final ThermalLevel thermalLevel;

  /// 1.0 is the point where Android reports severe throttling.
  final double? thermalHeadroom;
}

enum ThermalLevel {
  unknown('Not available'),
  normal('Normal'),
  warm('Warm'),
  hot('Hot, slowing down'),
  critical('Critical');

  const ThermalLevel(this.label);

  final String label;

  bool get isThrottling => this == hot || this == critical;
}
