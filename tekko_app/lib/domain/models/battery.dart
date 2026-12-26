// One reading of the battery, with the figures that can be worked out from it.
// A null means the phone does not provide that reading, or gave one that
// cannot be true.

import '../diagnostics/diagnostics_config.dart';

/// What the operating system itself says about the battery.
enum BatteryHealth {
  good('Good'),
  overheating('Overheating'),
  dead('Dead'),
  overVoltage('Over voltage'),
  failing('Failing'),
  cold('Too cold');

  const BatteryHealth(this.label);

  final String label;
}

enum PowerSource {
  charger('Wall charger'),
  usb('USB port'),
  wireless('Wireless'),
  dock('Dock');

  const PowerSource(this.label);

  final String label;
}

enum ChargeState {
  charging('Charging'),
  full('Full'),
  discharging('Running on battery'),
  notCharging('Not charging');

  const ChargeState(this.label);

  final String label;
}

class BatteryReading {
  const BatteryReading({
    this.percent,
    this.isPlugged = false,
    this.source,
    this.chargeState,
    this.health,
    this.technology,
    this.celsius,
    this.volts,
    this.milliamps,
    this.chargeMah,
    this.cycleCount,
    this.designMah,
  });

  factory BatteryReading.fromMap(Map<Object?, Object?> map) => BatteryReading(
    percent: map['percent'] as int?,
    isPlugged: map['isPlugged'] as bool? ?? false,
    source: PowerSource.values.asNameMap()[map['plug']],
    chargeState: ChargeState.values.asNameMap()[map['chargeState']],
    health: BatteryHealth.values.asNameMap()[map['health']],
    technology: map['technology'] as String?,
    celsius: (map['celsius'] as num?)?.toDouble(),
    volts: _within((map['volts'] as num?)?.toDouble(), _lowestVolts, _topVolts),
    milliamps: _current(map['currentRaw'] as int?),
    chargeMah: switch (map['chargeMicroAmpHours']) {
      final int value when value > 0 => value / 1000,
      _ => null,
    },
    cycleCount: switch (map['cycleCount']) {
      final int value when value > 0 => value,
      _ => null,
    },
    designMah: switch ((map['designMah'] as num?)?.toDouble()) {
      // Android's stand-in when a maker never filled the figure in.
      _placeholderDesignMah => null,
      final value => _within(value, _smallestMah, _largestMah),
    },
  );

  static const _lowestVolts = 2.0;
  static const _topVolts = 20.0;
  static const _smallestMah = 500.0;
  static const _largestMah = 30000.0;
  static const _placeholderDesignMah = 1000.0;

  /// A phone with its screen on cannot draw less than this in microamps, so a
  /// smaller figure was sent in milliamps, as some makers do.
  static const _smallestMicroamps = 20000;
  static const _largestMilliamps = 20000.0;

  final int? percent;
  final bool isPlugged;
  final PowerSource? source;
  final ChargeState? chargeState;
  final BatteryHealth? health;
  final String? technology;
  final double? celsius;
  final double? volts;

  /// How hard current is flowing, in either direction. Makers disagree about
  /// the sign, so [isPlugged] says which way it goes.
  final double? milliamps;

  /// Charge held right now.
  final double? chargeMah;
  final int? cycleCount;

  /// The capacity the battery was built with.
  final double? designMah;

  /// Power is arriving through the port rather than a wireless pad.
  bool get hasCablePower => isPlugged && source != PowerSource.wireless;

  double? get watts {
    final volts = this.volts;
    final milliamps = this.milliamps;
    return volts == null || milliamps == null ? null : volts * milliamps / 1000;
  }

  /// What a full charge would hold now, estimated from the charge held and the
  /// percentage. Too rough to use when the battery is nearly empty.
  double? get fullChargeMah {
    final charge = chargeMah;
    final level = percent;
    if (charge == null ||
        level == null ||
        level < DiagnosticsConfig.batteryMinPercentForCapacity) {
      return null;
    }
    return _within(charge * 100 / level, _smallestMah, _largestMah);
  }

  /// [fullChargeMah] as a share of [designMah].
  double? get healthPercent {
    final full = fullChargeMah;
    final design = designMah;
    if (full == null || design == null) return null;
    // Far outside this, one of the two figures is wrong.
    return _within(full * 100 / design, 20, 120);
  }

  bool get isWorn => switch (healthPercent) {
    final percent? => percent < DiagnosticsConfig.batteryWornPercent,
    null => false,
  };

  /// True when the system itself reports something wrong.
  bool get hasFault => health != null && health != BatteryHealth.good;

  static double? _within(double? value, double lowest, double highest) =>
      value == null || value < lowest || value > highest ? null : value;

  static double? _current(int? raw) {
    if (raw == null || raw == 0) return null;
    final size = raw.abs();
    final milliamps = size < _smallestMicroamps ? size.toDouble() : size / 1000;
    return milliamps > _largestMilliamps ? null : milliamps;
  }
}
