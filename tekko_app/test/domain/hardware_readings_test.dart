// How raw answers from the phone turn into what the new tests show.

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/models/battery.dart';
import 'package:tekko_app/domain/models/biometric.dart';
import 'package:tekko_app/domain/models/radios.dart';
import 'package:tekko_app/domain/models/sensors.dart';

void main() {
  group('proximity', () {
    SensorTrace trace(double maxRange, List<double> seen) => SensorTrace(
      maxRange: maxRange,
      values: [seen.last],
      lowest: [seen.reduce((a, b) => a < b ? a : b)],
      highest: [seen.reduce((a, b) => a > b ? a : b)],
    );

    test('a near-or-far sensor uses zero and its range', () {
      final covered = trace(5, [5, 0]);
      expect(covered.isNear, isTrue);
      expect(covered.hasBeenFar, isTrue);
    });

    test('a sensor that measures distance counts close as covered', () {
      expect(trace(100, [100]).hasBeenNear, isFalse);
      expect(trace(100, [100, 2]).hasBeenNear, isTrue);
    });

    test('a sensor with a range under the limit can still read far', () {
      expect(trace(1, [1]).isNear, isFalse);
    });

    test('nothing is known before the first answer', () {
      const silent = SensorTrace(maxRange: 5);
      expect(silent.isNear, isNull);
      expect(silent.hasBeenNear, isFalse);
      expect(silent.hasBeenFar, isFalse);
    });
  });

  test('an axis passes a limit in either direction', () {
    final trace = SensorTrace.fromMap(const {
      'maxRange': 39.2,
      'values': [0.1, 0.2, 9.8],
      'lowest': [-9.5, 0.0, 0.0],
      'highest': [0.3, 4.0, 9.8],
    });
    expect(trace.hasPassed(0, 7), isTrue);
    expect(trace.hasPassed(1, 7), isFalse);
    expect(trace.hasPassed(2, 7), isTrue);
    expect(trace.hasPassed(3, 7), isFalse);
  });

  test('wireless power says nothing about the port', () {
    final pad = BatteryReading.fromMap(const {
      'isPlugged': true,
      'plug': 'wireless',
      'chargeState': 'charging',
    });
    expect(pad.hasCablePower, isFalse);
    expect(pad.chargeState, ChargeState.charging);
    final cable = BatteryReading.fromMap(const {
      'isPlugged': true,
      'plug': 'usb',
    });
    expect(cable.hasCablePower, isTrue);
  });

  test('SIM signal is worded from its bars and strength', () {
    final status = SimStatus.fromMap(const {
      'slots': ['empty', 'ready', 'something new'],
      'signalLevel': 2,
      'dbm': -101,
    });
    expect(status.slots, [SimState.empty, SimState.ready, SimState.unknown]);
    expect(status.hasCard, isTrue);
    expect(status.signal, 'Fair, 2 of 4, -101 dBm');
    expect(const SimStatus(slots: []).signal, isNull);
  });

  test('satellites in view are enough to judge GPS before a fix', () {
    final searching = GpsStatus.fromMap(const {
      'enabled': true,
      'satellitesSeen': 6,
    });
    expect(searching.hasFix, isFalse);
    expect(searching.hasSignal, isTrue);
    expect(GpsStatus.fromMap(const {'enabled': true}).hasSignal, isFalse);
  });

  test('a rejected finger still shows the sensor read it', () {
    final rejected = UnlockAttempt.fromMap(const {
      'accepted': false,
      'rejected': 2,
    });
    expect(rejected.didSenseSomething, isTrue);
    expect(const UnlockAttempt(isAccepted: false).didSenseSomething, isFalse);
  });
}
