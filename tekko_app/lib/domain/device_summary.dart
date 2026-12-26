// Turns the raw facts about a phone into the labelled readings of the details
// page, and into text that can be shared.

import 'dart:math';

import 'cpu_core_names.dart';
import 'format.dart';
import 'models/device_details.dart';
import 'models/device_info.dart';

enum DetailTab {
  processor('Processor'),
  memory('Memory'),
  screen('Screen'),
  battery('Battery'),
  system('System'),
  sensors('Sensors');

  const DetailTab(this.label);

  final String label;
}

/// One reading. A null value shows as "Not available".
typedef Detail = (String label, String? value);

class DetailSection {
  const DetailSection(this.tab, this.title, this.rows);

  final DetailTab tab;
  final String title;
  final List<Detail> rows;
}

/// Screens outside this range mean the phone reported a false pixel density.
const _smallestScreenInches = 3.0;
const _largestScreenInches = 20.0;

/// No processor runs below this, so a lower figure is a false reading.
const _lowestRealKhz = 10000;

List<DetailSection> describeDevice(
  DeviceInfo info,
  DeviceConditions conditions,
  DeviceDetails details,
) => [
  ..._processor(info, details),
  ..._memory(info, conditions, details),
  _screen(info, details),
  _battery(conditions, details),
  _system(info, details),
  _sensors(details),
];

List<DetailSection> _processor(DeviceInfo info, DeviceDetails details) {
  final abis = details.list('abis');
  final performance = details.number('performanceCores');
  final efficiency = details.number('efficiencyCores');
  final governors = {
    for (final core in details.cores)
      if (core.governor case final governor?) governor,
  };
  return [
    DetailSection(DetailTab.processor, 'Chip', [
      ('Name', info.chip),
      ('Cores', '${info.cores}'),
      if (performance != null) ('Performance cores', '${performance.round()}'),
      if (efficiency != null) ('Efficiency cores', '${efficiency.round()}'),
      if (abis.isNotEmpty) ('Instruction sets', abis.join(', ')),
    ]),
    DetailSection(DetailTab.processor, 'Core groups', [
      if (details.cores.isEmpty) ('Clock speeds', null),
      ..._clusters(details.cores),
      if (governors.isNotEmpty) ('Speed control', governors.join(', ')),
    ]),
    if (details.cores.isNotEmpty)
      DetailSection(DetailTab.processor, 'Speed right now', [
        for (final (index, core) in details.cores.indexed)
          ('Core ${index + 1}', _clock(core.currentKhz)),
      ]),
    DetailSection(DetailTab.processor, 'Graphics', [
      ('Name', details.text('gpuName')),
      if (details.text('gpuMaker') case final maker?) ('Maker', maker),
      if (details.text('graphicsVersion') case final version?)
        ('OpenGL version', version),
    ]),
  ];
}

/// Cores of the same design and top speed, slowest group first.
List<Detail> _clusters(List<CpuCore> cores) {
  final groups = <(int?, int?, int?), List<CpuCore>>{};
  for (final core in cores) {
    (groups[(core.maxKhz, core.implementer, core.part)] ??= []).add(core);
  }
  final ordered = groups.values.toList()
    ..sort((a, b) => (a.first.maxKhz ?? 0).compareTo(b.first.maxKhz ?? 0));
  return [
    for (final group in ordered)
      (_groupName(group.length, group.first), _clockRange(group.first)),
  ];
}

String _groupName(int count, CpuCore core) {
  final name = cpuCoreName(implementer: core.implementer, part: core.part);
  if (name != null) return '$count × $name';
  return count == 1 ? '1 core' : '$count cores';
}

String? _clockRange(CpuCore core) {
  final highest = _clock(core.maxKhz);
  if (highest == null) return null;
  final lowest = _clock(core.minKhz);
  return lowest == null ? 'Up to $highest' : '$lowest to $highest';
}

String? _clock(int? khz) => switch (khz) {
  null || < _lowestRealKhz => null,
  >= 1000000 => '${(khz / 1000000).toStringAsFixed(2)} GHz',
  _ => '${(khz / 1000).round()} MHz',
};

List<DetailSection> _memory(
  DeviceInfo info,
  DeviceConditions conditions,
  DeviceDetails details,
) {
  final total = info.ramBytes;
  final available = conditions.availableRamBytes;
  final storage = info.storageTotalBytes;
  final free = conditions.storageFreeBytes;
  final swap = details.number('swapTotalBytes');
  final swapFree = details.number('swapFreeBytes');
  // iOS only says how much more this one app may use.
  final isIos = info.osName != 'Android';
  String? size(num? bytes) => bytes == null ? null : formatBytes(bytes.round());

  return [
    DetailSection(DetailTab.memory, 'Memory (RAM)', [
      ('Total', size(total)),
      (isIos ? 'Free to Tekko' : 'Free now', size(available)),
      if (!isIos)
        (
          'In use',
          size(total == null || available == null ? null : total - available),
        ),
      if (swap != null) ('Swap space', size(swap)),
      if (swap != null) ('Swap free', size(swapFree ?? 0)),
    ]),
    DetailSection(DetailTab.memory, 'Storage', [
      ('Usable', size(storage)),
      ('Free now', size(free)),
      ('In use', size(storage == null || free == null ? null : storage - free)),
    ]),
  ];
}

DetailSection _screen(DeviceInfo info, DeviceDetails details) {
  final width = details.number('screenWidth');
  final height = details.number('screenHeight');
  final xdpi = details.number('xdpi');
  final ydpi = details.number('ydpi');
  double? inches;
  if (width != null && height != null && xdpi != null && ydpi != null) {
    final diagonal = sqrt(pow(width / xdpi, 2) + pow(height / ydpi, 2));
    if (diagonal >= _smallestScreenInches && diagonal <= _largestScreenInches) {
      inches = diagonal;
    }
  }
  final rates = {
    for (final rate in details.list('refreshRates'))
      if (double.tryParse(rate) case final hertz?) hertz.round(),
  }.toList()..sort();
  final density = details.number('densityDpi');
  final maximum = info.maxRefreshRate;

  return DetailSection(DetailTab.screen, 'Screen', [
    (
      'Resolution',
      width == null || height == null
          ? null
          : '${width.round()} × ${height.round()}',
    ),
    (
      'Estimated size',
      inches == null ? null : '${inches.toStringAsFixed(1)} in',
    ),
    ('Reported pixel density', xdpi == null ? null : '${xdpi.round()} ppi'),
    if (density != null) ('Layout density', '${density.round()} dpi'),
    ('Highest refresh rate', maximum == null ? null : '${maximum.round()} Hz'),
    ('Refresh rates', rates.isEmpty ? null : '${rates.join(', ')} Hz'),
  ]);
}

DetailSection _battery(DeviceConditions conditions, DeviceDetails details) {
  final level = conditions.batteryPercent;
  final celsius = conditions.batteryCelsius;
  final volts = details.number('batteryVolts');
  final thermal = conditions.thermalLevel;
  return DetailSection(DetailTab.battery, 'Battery and heat', [
    ('Charge', level == null ? null : '$level%'),
    ('Charging', conditions.isCharging ? 'Yes' : 'No'),
    ('Powered by', details.text('powerSource')),
    (
      'Temperature',
      celsius == null ? null : '${celsius.toStringAsFixed(1)} °C',
    ),
    ('Voltage', volts == null ? null : '${volts.toStringAsFixed(2)} V'),
    ('Type', details.text('batteryTechnology')),
    ('Low power mode', conditions.isLowPowerMode ? 'On' : 'Off'),
    ('Heat level', thermal == ThermalLevel.unknown ? null : thermal.label),
  ]);
}

DetailSection _system(DeviceInfo info, DeviceDetails details) {
  final apiLevel = details.number('apiLevel');
  final uptime = details.number('uptimeSeconds');
  return DetailSection(DetailTab.system, 'System', [
    ('Maker', info.manufacturer.isEmpty ? null : info.manufacturer),
    ('Model', info.model),
    ('Operating system', info.osLabel),
    if (apiLevel != null) ('API level', '${apiLevel.round()}'),
    for (final (label, key) in const [
      ('Security update', 'securityPatch'),
      ('Build', 'build'),
      ('Kernel', 'kernel'),
      ('Codename', 'codename'),
      ('Board', 'board'),
      ('Hardware', 'hardware'),
      ('Bootloader', 'bootloader'),
    ])
      if (details.text(key) case final value?) (label, value),
    ('Time since restart', uptime == null ? null : _duration(uptime.round())),
    if (info.isEmulator) ('Emulator', 'Yes'),
  ]);
}

String _duration(int seconds) {
  final time = Duration(seconds: seconds);
  return [
    if (time.inDays > 0) '${time.inDays} d',
    if (time.inHours > 0) '${time.inHours % 24} h',
    '${time.inMinutes % 60} min',
  ].join(' ');
}

DetailSection _sensors(DeviceDetails details) {
  final sensors = details.sensors;
  final present = sensors.where((sensor) => sensor.isPresent).length;
  return DetailSection(
    DetailTab.sensors,
    sensors.isEmpty ? 'Sensors' : '$present sensors reported',
    [
      if (sensors.isEmpty) ('Sensor list', null),
      for (final sensor in sensors)
        (
          sensor.name,
          sensor.maker ?? (sensor.isPresent ? 'Present' : 'Not detected'),
        ),
    ],
  );
}

String buildDetailsText(String deviceName, List<DetailSection> sections) {
  final buffer = StringBuffer()..writeln('$deviceName, checked with Tekko');
  for (final section in sections) {
    buffer.writeln('\n${section.title}');
    for (final (label, value) in section.rows) {
      buffer.writeln('  $label: ${value ?? 'Not available'}');
    }
  }
  return buffer.toString().trimRight();
}
