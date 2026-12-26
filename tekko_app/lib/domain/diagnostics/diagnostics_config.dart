// Sizes, intervals, and thresholds for the tests that measure something, and
// for the pages that show readings.

import '../models/hardware_test.dart';

abstract final class DiagnosticsConfig {
  static const _mebibyte = 1024 * 1024;

  /// The basic check: the faults phones most often come in with.
  static const basicTests = [
    HardwareTest.pixels,
    HardwareTest.touch,
    HardwareTest.speakers,
    HardwareTest.earpiece,
    HardwareTest.microphone,
    HardwareTest.rearCamera,
    HardwareTest.frontCamera,
    HardwareTest.buttons,
    HardwareTest.battery,
    HardwareTest.chargingPort,
  ];

  /// Share of the free memory the RAM test borrows. Taking more makes the
  /// system close the app.
  static const memoryShare = 0.5;
  static const memoryBlockBytes = 32 * _mebibyte;
  static const memoryMinBytes = 128 * _mebibyte;
  static const memoryMaxBytes = 2048 * _mebibyte;

  /// A 32-bit app runs out of addresses long before a phone runs out of memory.
  static const memoryMax32BitBytes = 512 * _mebibyte;

  /// Used when the phone does not say how much memory is free.
  static const memoryUnknownBytes = 256 * _mebibyte;

  static const storageBlockBytes = _mebibyte;
  static const storageChoices = [250000000, 1000000000, 4000000000];
  static const storageDefaultBytes = 1000000000;

  /// Left free so the phone stays usable while the test file exists.
  static const storageReserveBytes = 512 * _mebibyte;

  static const detailsRefresh = Duration(seconds: 2);

  static const liveRefresh = Duration(seconds: 1);

  /// Readings kept for each live chart.
  static const liveHistory = 60;

  static const batteryRefresh = Duration(seconds: 2);
  static const batteryLoadLength = Duration(minutes: 2);

  /// A weak battery can switch the phone off under load when lower than this.
  static const batteryLoadMinPercent = 15;

  /// The load stops here to protect the battery.
  static const batteryLoadMaxCelsius = 45.0;

  /// Below this the capacity estimate is too rough to show.
  static const batteryMinPercentForCapacity = 30;

  /// The usual point at which a battery is replaced.
  static const batteryWornPercent = 80;

  /// How often the tests that watch the phone read it again.
  static const watchRefresh = Duration(milliseconds: 500);

  /// Long enough to move the charging plug in every direction.
  static const wiggleLength = Duration(seconds: 10);

  /// Closer than this counts as covered. Most sensors only say near or far.
  static const proximityNearCm = 5.0;

  /// In m/s². Gravity is 9.8, so an axis past this is close to upright.
  static const tiltThreshold = 7.0;

  /// In radians per second, about a quarter turn in one second.
  static const turnThreshold = 1.5;
}
