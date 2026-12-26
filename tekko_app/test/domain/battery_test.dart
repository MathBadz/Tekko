// Battery figures, the load summary, and network rates.

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/diagnostics/battery_load.dart';
import 'package:tekko_app/domain/models/battery.dart';
import 'package:tekko_app/domain/models/device_details.dart';
import 'package:tekko_app/domain/models/live_stats.dart';

void main() {
  group('a battery reading', () {
    test('reads current in microamps or milliamps, either direction', () {
      double? milliamps(int raw) =>
          BatteryReading.fromMap({'currentRaw': raw}).milliamps;
      expect(milliamps(-850000), 850);
      expect(milliamps(850000), 850);
      expect(milliamps(-850), 850);
      expect(milliamps(0), isNull);
      expect(milliamps(99000000), isNull);
    });

    test('estimates health from the charge held and the percentage', () {
      final reading = BatteryReading.fromMap(const {
        'percent': 50,
        'chargeMicroAmpHours': 2000000,
        'designMah': 5000.0,
      });
      expect(reading.fullChargeMah, 4000);
      expect(reading.healthPercent, 80);
      expect(reading.isWorn, isFalse);
    });

    test('shows no estimate when the battery is nearly empty', () {
      const reading = BatteryReading(
        percent: 12,
        chargeMah: 500,
        designMah: 5000,
      );
      expect(reading.fullChargeMah, isNull);
      expect(reading.healthPercent, isNull);
    });

    test('drops figures that cannot be true', () {
      final reading = BatteryReading.fromMap(const {
        'percent': 100,
        'chargeMicroAmpHours': 10000,
        'designMah': 1000.0,
        'volts': 0.0,
        'cycleCount': 0,
      });
      expect(reading.fullChargeMah, isNull);
      expect(reading.designMah, isNull);
      expect(reading.volts, isNull);
      expect(reading.cycleCount, isNull);
    });

    test('shows no health when the two capacities cannot both be right', () {
      const reading = BatteryReading(
        percent: 100,
        chargeMah: 9000,
        designMah: 4000,
      );
      expect(reading.healthPercent, isNull);
    });

    test('has a fault only when the system says so', () {
      expect(const BatteryReading().hasFault, isFalse);
      expect(
        const BatteryReading(health: BatteryHealth.good).hasFault,
        isFalse,
      );
      expect(const BatteryReading(health: BatteryHealth.dead).hasFault, isTrue);
    });
  });

  test('a load summary compares the readings with the one at rest', () {
    const before = BatteryReading(
      percent: 60,
      celsius: 30,
      volts: 4.0,
      chargeMah: 2400,
    );
    final result = summariseLoad(before, const [
      BatteryReading(percent: 60, celsius: 32, volts: 3.8, milliamps: 1000),
      BatteryReading(
        percent: 59,
        celsius: 33,
        volts: 3.9,
        milliamps: 1000,
        chargeMah: 2360,
      ),
    ], const Duration(minutes: 2));
    expect(result.averageWatts, closeTo(3.85, 0.001));
    expect(result.usedMah, 40);
    expect(result.percentDropped, 1);
    expect(result.degreesGained, 3);
    expect(result.voltsDropped, closeTo(0.2, 0.001));
    expect(result.hoursFromFull, 4);
  });

  test('a load summary leaves unknown figures unknown', () {
    final result = summariseLoad(const BatteryReading(chargeMah: 2400), const [
      BatteryReading(chargeMah: 2400),
    ], const Duration(minutes: 2));
    expect(result.averageWatts, isNull);
    expect(result.usedMah, isNull);
    expect(result.percentDropped, isNull);
    expect(result.hoursFromFull, isNull);
  });

  test('clock speeds no processor could run at are dropped', () {
    final core = CpuCore.fromMap(const {'maxKhz': 2, 'currentKhz': 1});
    expect(core.maxKhz, isNull);
    expect(core.currentKhz, isNull);
    final stats = LiveStats.fromMap(const {
      'cpuCores': [
        {'currentKhz': 1},
        {'currentKhz': 2000000},
      ],
    });
    expect(stats.averageKhz, 2000000);
  });

  test('a network rate needs two readings and time between them', () {
    expect(bytesPerSecond(1000, 5000, 2000), 2000);
    expect(bytesPerSecond(null, 5000, 2000), isNull);
    expect(bytesPerSecond(1000, 5000, 0), isNull);
    expect(bytesPerSecond(5000, 1000, 1000), isNull);
  });
}
