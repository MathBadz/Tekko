// The deeper facts shown on the phone details page. A null means the phone
// does not provide that reading.

import '../format.dart';

class CpuCore {
  const CpuCore({
    this.minKhz,
    this.maxKhz,
    this.currentKhz,
    this.governor,
    this.implementer,
    this.part,
  });

  factory CpuCore.fromMap(Map<Object?, Object?> map) => CpuCore(
    minKhz: _speed(map['minKhz']),
    maxKhz: _speed(map['maxKhz']),
    currentKhz: _speed(map['currentKhz']),
    governor: map['governor'] as String?,
    implementer: map['implementer'] as int?,
    part: map['part'] as int?,
  );

  /// Some phones answer with figures no processor could run at.
  static int? _speed(Object? khz) =>
      khz is int && khz >= lowestRealKhz ? khz : null;

  final int? minKhz;
  final int? maxKhz;
  final int? currentKhz;
  final String? governor;

  /// Who designed the core, and which design, as ARM numbers them.
  final int? implementer;
  final int? part;
}

class SensorInfo {
  const SensorInfo(this.name, {this.maker, this.isPresent = true});

  factory SensorInfo.fromMap(Map<Object?, Object?> map) => SensorInfo(
    map['name'] as String? ?? 'Unnamed sensor',
    maker: map['maker'] as String?,
    isPresent: map['isPresent'] as bool? ?? true,
  );

  final String name;
  final String? maker;
  final bool isPresent;
}

class DeviceDetails {
  const DeviceDetails._(this._map, this.cores, this.sensors);

  factory DeviceDetails.fromMap(Map<Object?, Object?> map) => DeviceDetails._(
    map,
    [
      for (final core in map['cpuCores'] as List? ?? const [])
        CpuCore.fromMap(core as Map),
    ],
    [
      for (final sensor in map['sensors'] as List? ?? const [])
        SensorInfo.fromMap(sensor as Map),
    ],
  );

  final Map<Object?, Object?> _map;
  final List<CpuCore> cores;
  final List<SensorInfo> sensors;

  /// An empty or "unknown" answer counts as no answer.
  String? text(String key) {
    final value = '${_map[key] ?? ''}'.trim();
    return value.isEmpty || value.toLowerCase() == 'unknown' ? null : value;
  }

  /// Zero and below are how Android says it does not know.
  double? number(String key) {
    final value = _map[key];
    return value is num && value > 0 ? value.toDouble() : null;
  }

  List<String> list(String key) => [
    for (final item in _map[key] as List? ?? const []) '$item',
  ];
}
