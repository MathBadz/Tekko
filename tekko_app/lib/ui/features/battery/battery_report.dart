// Words for battery figures, used on screen and in the report.

import '../../../domain/diagnostics/battery_load.dart';
import '../../../domain/models/battery.dart';

String? formatMah(double? value) =>
    value == null ? null : '${value.round()} mAh';

String? formatWatts(double? value) =>
    value == null ? null : '${value.toStringAsFixed(1)} W';

String? formatCelsius(double? value) =>
    value == null ? null : '${value.toStringAsFixed(1)} °C';

String? formatVolts(double? value) =>
    value == null ? null : '${value.toStringAsFixed(2)} V';

List<(String, String?)> loadRows(BatteryLoadResult result) => [
  ('Power drawn', formatWatts(result.averageWatts)),
  ('Charge used', formatMah(result.usedMah)),
  (
    'Percent lost',
    result.percentDropped == null ? null : '${result.percentDropped}%',
  ),
  ('Heat gained', formatCelsius(result.degreesGained)),
  ('Voltage drop', formatVolts(result.voltsDropped)),
  (
    'Full battery at this load',
    result.hoursFromFull == null
        ? null
        : 'About ${result.hoursFromFull!.toStringAsFixed(1)} h',
  ),
];

/// Only what the phone gave; the report leaves the rest out.
Map<String, String> batteryMeasurements(
  BatteryReading? reading,
  BatteryLoadResult? result,
) {
  final full = formatMah(reading?.fullChargeMah);
  final health = reading?.healthPercent;
  return {
    'Android says': ?reading?.health?.label,
    if (health != null) 'Health (estimate)': '${health.round()}%',
    'Full charge (estimate)': ?full,
    'Designed for': ?formatMah(reading?.designMah),
    if (reading?.cycleCount case final cycles?) 'Charge cycles': '$cycles',
    'Temperature': ?formatCelsius(reading?.celsius),
    if (result != null)
      for (final (label, value) in loadRows(result)) label: ?value,
  };
}
