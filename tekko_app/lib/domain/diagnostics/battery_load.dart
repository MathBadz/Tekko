// What a battery did while the phone was working hard.

import 'dart:math';

import '../models/battery.dart';

class BatteryLoadResult {
  const BatteryLoadResult({
    required this.took,
    this.averageWatts,
    this.usedMah,
    this.percentDropped,
    this.degreesGained,
    this.voltsDropped,
    this.hoursFromFull,
  });

  final Duration took;
  final double? averageWatts;
  final double? usedMah;
  final int? percentDropped;
  final double? degreesGained;

  /// How far the voltage sagged from the reading taken before the load.
  final double? voltsDropped;

  /// How long a full charge would last at the average current of this load.
  final double? hoursFromFull;
}

/// [before] is read with the phone at rest, [during] while it works.
BatteryLoadResult summariseLoad(
  BatteryReading before,
  List<BatteryReading> during,
  Duration took,
) {
  final last = during.isEmpty ? null : during.last;
  final watts = _average([for (final reading in during) ?reading.watts]);
  final milliamps = _average([
    for (final reading in during) ?reading.milliamps,
  ]);
  final volts = [for (final reading in during) ?reading.volts];
  final full = before.fullChargeMah;

  return BatteryLoadResult(
    took: took,
    averageWatts: watts,
    // Some phones count in steps too coarse to move in a short test, so no
    // change is reported as unknown rather than as nothing used.
    usedMah: _positive(_difference(before.chargeMah, last?.chargeMah)),
    percentDropped: switch ((before.percent, last?.percent)) {
      (final from?, final to?) when from >= to => from - to,
      _ => null,
    },
    degreesGained: _difference(last?.celsius, before.celsius),
    voltsDropped: volts.isEmpty
        ? null
        : _positive(_difference(before.volts, volts.reduce(min))),
    hoursFromFull: full == null || milliamps == null ? null : full / milliamps,
  );
}

double? _average(List<double> values) => values.isEmpty
    ? null
    : values.reduce((sum, value) => sum + value) / values.length;

double? _difference(double? from, double? take) =>
    from == null || take == null ? null : from - take;

double? _positive(double? value) => value == null || value <= 0 ? null : value;
