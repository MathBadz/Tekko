// Memory patterns, test sizing, and the wording of the phone details.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/device_summary.dart';
import 'package:tekko_app/domain/diagnostics/diagnostics_config.dart';
import 'package:tekko_app/domain/diagnostics/memory_pattern.dart';
import 'package:tekko_app/domain/models/device_details.dart';
import 'package:tekko_app/domain/models/device_info.dart';

const _mebibyte = 1024 * 1024;

DeviceInfo _device({String osName = 'Android'}) => DeviceInfo(
  manufacturer: 'Google',
  model: 'Pixel 8',
  osName: osName,
  osVersion: '16',
  cores: 8,
  filesDirectory: '/f',
  cacheDirectory: '/c',
  ramBytes: 8000000000,
  storageTotalBytes: 128000000000,
);

String? _value(List<DetailSection> sections, String label) => sections
    .expand((section) => section.rows)
    .firstWhere((row) => row.$1 == label)
    .$2;

void main() {
  test('every pattern reads back clean and catches one flipped bit', () {
    for (final pattern in MemoryPattern.values) {
      final words = Uint32List(1024);
      pattern.fill(words, 500);
      expect(pattern.countWrong(words, 500), 0, reason: pattern.label);
      words[37] ^= 1 << 20;
      expect(pattern.countWrong(words, 500), 1, reason: pattern.label);
    }
  });

  test('position values catch data coming back from the wrong place', () {
    final words = Uint32List(256);
    MemoryPattern.positions.fill(words, 0);
    expect(MemoryPattern.positions.countWrong(words, 256), 256);
  });

  test('the RAM test borrows part of the free memory, within limits', () {
    int? sized(int? free, {bool is32Bit = false}) =>
        memoryTestBytes(free, is32Bit: is32Bit);

    expect(sized(1000 * _mebibyte), 480 * _mebibyte);
    expect(sized(10000 * _mebibyte), DiagnosticsConfig.memoryMaxBytes);
    expect(
      sized(10000 * _mebibyte, is32Bit: true),
      DiagnosticsConfig.memoryMax32BitBytes,
    );
    expect(sized(200 * _mebibyte), isNull);
    expect(sized(null), DiagnosticsConfig.memoryUnknownBytes);
  });

  test('the storage test never takes the reserved space', () {
    int? choice(int? free) => largestStorageChoice(free, wanted: 1000000000);

    expect(choice(64000000000), 1000000000);
    expect(choice(900000000), 250000000);
    expect(choice(300000000), isNull);
    expect(choice(null), 1000000000);
  });

  test('cores are grouped by design and speed, slowest first', () {
    final details = DeviceDetails.fromMap({
      'cpuCores': [
        for (var i = 0; i < 2; i++)
          {'maxKhz': 2850000, 'implementer': 0x41, 'part': 0xd41},
        for (var i = 0; i < 6; i++)
          {
            'minKhz': 300000,
            'maxKhz': 2000000,
            'implementer': 0x41,
            'part': 0xd05,
          },
      ],
    });
    final rows = describeDevice(
      _device(),
      const DeviceConditions(),
      details,
    ).firstWhere((section) => section.title == 'Core groups').rows;

    expect(rows, [
      ('6 × Cortex-A55', '300 MHz to 2.00 GHz'),
      ('2 × Cortex-A78', 'Up to 2.85 GHz'),
    ]);
  });

  test('impossible clock speeds are not shown', () {
    // An Android emulator reports top speeds of 1 and 2 kHz.
    final rows = describeDevice(
      _device(),
      const DeviceConditions(),
      DeviceDetails.fromMap(const {
        'cpuCores': [
          {'minKhz': 1, 'maxKhz': 2, 'currentKhz': 3087092},
        ],
      }),
    ).firstWhere((section) => section.title == 'Core groups').rows;
    expect(rows, [('1 core', null)]);
  });

  test('readings the phone withholds stay unknown', () {
    final sections = describeDevice(
      _device(),
      const DeviceConditions(),
      DeviceDetails.fromMap(const {
        'gpuName': 'unknown',
        'xdpi': 0.0,
        'screenWidth': 1080,
        'screenHeight': 2400,
      }),
    );

    expect(_value(sections, 'Charge'), isNull);
    expect(_value(sections, 'Voltage'), isNull);
    expect(_value(sections, 'Estimated size'), isNull);
    expect(_value(sections, 'Name'), isNull);
    expect(_value(sections, 'Resolution'), '1080 × 2400');
  });

  test('a false pixel density does not produce a screen size', () {
    final sections = describeDevice(
      _device(),
      const DeviceConditions(),
      DeviceDetails.fromMap(const {
        'screenWidth': 1080,
        'screenHeight': 2400,
        'xdpi': 40.0,
        'ydpi': 40.0,
      }),
    );
    expect(_value(sections, 'Estimated size'), isNull);
  });

  test('iPhone memory is worded as what Tekko may still use', () {
    final sections = describeDevice(
      _device(osName: 'iOS'),
      const DeviceConditions(availableRamBytes: 2000000000),
      DeviceDetails.fromMap(const {}),
    );
    expect(_value(sections, 'Free to Tekko'), '2.0 GB');
    final memory = sections.firstWhere((s) => s.title == 'Memory (RAM)');
    expect(memory.rows.any((row) => row.$1 == 'In use'), false);
  });

  test('shared details say when a reading is not available', () {
    final text = buildDetailsText('Pixel 8', const [
      DetailSection(DetailTab.battery, 'Battery', [('Voltage', null)]),
    ]);
    expect(text, contains('Voltage: Not available'));
  });
}
