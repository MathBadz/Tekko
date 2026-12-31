// Latency maths, signal wording, report text, and saved-data round trips.

import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/models/check_mode.dart';
import 'package:tekko_app/domain/models/device_check.dart';
import 'package:tekko_app/domain/models/device_info.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/domain/models/wireless.dart';
import 'package:tekko_app/domain/report_text.dart';
import 'package:tekko_app/ui/features/screen_tests/refresh_rate_test_screen.dart';
import 'package:tekko_app/ui/features/screen_tests/touch_grid.dart';

DeviceCheck _check(Map<HardwareTest, TestOutcome> outcomes) => DeviceCheck(
  id: '1',
  startedAt: DateTime(2026, 3, 4, 9, 5),
  deviceName: 'Pixel 8',
  osLabel: 'Android 16',
  jobReference: 'A-102',
  results: {
    for (final MapEntry(key: test, value: outcome) in outcomes.entries)
      test: TestResult(
        test: test,
        outcome: outcome,
        recordedAt: DateTime(2026),
        measurements: const {'Reading': '42'},
      ),
  },
);

void main() {
  test('latency counts lost attempts and ignores them in the median', () {
    final reading = LatencyReading.fromSamples([10, null, 20, 12, null]);
    expect(reading.medianMs, 12);
    expect(reading.lossPercent, 40);
    expect(reading.jitterMs, 9);
  });

  test('latency with no answers has no median', () {
    final reading = LatencyReading.fromSamples([null, null]);
    expect(reading.medianMs, isNull);
    expect(reading.lossPercent, 100);
  });

  test('signal and band wording', () {
    expect(SignalQuality.fromDbm(-45), SignalQuality.strong);
    expect(SignalQuality.fromDbm(-70), SignalQuality.usable);
    expect(SignalQuality.fromDbm(-88), SignalQuality.weak);
    expect(wifiBand(2437), '2.4 GHz');
    expect(wifiBand(5745), '5 GHz');
    expect(wifiBand(5955), '6 GHz');
  });

  test('unsupported thermal headroom becomes unknown', () {
    expect(
      DeviceConditions.fromMap(const {
        'thermalHeadroom': double.nan,
      }).thermalHeadroom,
      isNull,
    );
    expect(
      DeviceConditions.fromMap(const {'thermalHeadroom': 0.0}).thermalHeadroom,
      isNull,
    );
  });

  test('the maker is not repeated in the device name', () {
    DeviceInfo device(String maker, String model) => DeviceInfo.fromMap({
      'manufacturer': maker,
      'model': model,
      'filesDirectory': '/f',
      'cacheDirectory': '/c',
    });
    expect(device('samsung', 'SM-S918B').displayName, 'Samsung SM-S918B');
    expect(device('Apple', 'Apple iPhone').displayName, 'Apple iPhone');
  });

  test('the headline never claims a pass while tests are missing', () {
    expect(_check({}).headline, 'No tests run yet');
    expect(
      _check({HardwareTest.touch: TestOutcome.passed}).headline,
      'No faults so far, ${HardwareTest.values.length - 1} not tested',
    );
    expect(
      _check({HardwareTest.touch: TestOutcome.failed}).headline,
      '1 fault found',
    );
    final skippedOne = {
      for (final t in HardwareTest.values) t: TestOutcome.passed,
      HardwareTest.wifi: TestOutcome.skipped,
    };
    expect(_check(skippedOne).headline, 'No faults so far, 1 not tested');
    expect(
      _check({
        for (final t in HardwareTest.values) t: TestOutcome.passed,
      }).headline,
      'All tests passed',
    );
  });

  test('only a finished check without faults is clear', () {
    final passed = {for (final t in HardwareTest.values) t: TestOutcome.passed};
    expect(_check({}).isClear, isFalse);
    expect(_check(passed).isClear, isTrue);
    expect(_check({HardwareTest.touch: TestOutcome.passed}).isClear, isFalse);
    expect(
      _check({...passed, HardwareTest.wifi: TestOutcome.skipped}).isClear,
      isFalse,
    );
    expect(
      _check({...passed, HardwareTest.wifi: TestOutcome.failed}).isClear,
      isFalse,
    );
  });

  test('a basic check only waits for its own tests', () {
    final check = _check({
      for (final t in CheckMode.basic.tests) t: TestOutcome.passed,
    }).copyWith(mode: CheckMode.basic);
    expect(check.remaining, 0);
    expect(check.headline, 'All basic tests passed');
    expect(
      check.copyWith(mode: CheckMode.full).headline,
      'No faults so far, '
      '${HardwareTest.values.length - CheckMode.basic.tests.length} not tested',
    );
  });

  test('the chosen check is saved, and older saves count as full', () {
    final check = _check({
      HardwareTest.wifi: TestOutcome.passed,
    }).copyWith(mode: CheckMode.manual);
    final json = (jsonDecode(jsonEncode(check.toJson())) as Map)
        .cast<String, Object?>();
    expect(DeviceCheck.fromJson(json).mode, CheckMode.manual);
    expect(DeviceCheck.fromJson(json..remove('mode')).mode, CheckMode.full);
    expect(DeviceCheck.fromJson(_check({}).toJson()).mode, isNull);
    expect(buildReportText(check), contains('Check: Manual check'));
  });

  test('a check survives being saved and loaded', () {
    final check = _check({
      HardwareTest.wifi: TestOutcome.failed,
    }).copyWith(mode: CheckMode.full);
    final restored = DeviceCheck.fromJson(
      (jsonDecode(jsonEncode(check.toJson())) as Map).cast(),
    );
    expect(buildReportText(restored), buildReportText(check));
  });

  test('results for tests this version does not know are dropped', () {
    final json = _check({}).toJson()
      ..['results'] = [
        {'test': 'hologram', 'outcome': 'passed', 'recordedAt': '2026-01-01'},
      ];
    expect(DeviceCheck.fromJson(json).results, isEmpty);
  });

  test('report text lists the job, results, and untested items', () {
    final text = buildReportText(
      _check({HardwareTest.touch: TestOutcome.failed}),
    );
    expect(text, contains('Job: A-102'));
    expect(text, contains('Date: 2026-03-04 09:05'));
    expect(text, contains('Touch coverage: Fail'));
    expect(text, contains('Speakers: Not run'));
  });

  test('a fast diagonal swipe leaves no gaps in the touch grid', () {
    const size = Size(400, 800);
    final grid = TouchGrid.forSize(size)
      ..touchLine(Offset.zero, const Offset(399, 799), size);
    for (var row = 0; row < grid.rows; row++) {
      final isReached = [
        for (var column = 0; column < grid.columns; column++)
          grid.isTouched(column, row),
      ].contains(true);
      expect(isReached, isTrue, reason: 'row $row');
    }
    expect(grid.isComplete, isFalse);
  });

  test('refresh rate ignores a single late frame', () {
    final times = [Duration.zero];
    for (var i = 0; i < 120; i++) {
      times.add(times.last + Duration(microseconds: i == 60 ? 25000 : 8333));
    }
    final reading = FrameRateReading.fromTimestamps(times);
    expect(reading.hertz.round(), 120);
    expect(reading.latePercent, closeTo(100 / 120, 0.01));
  });

  test('a guided check knows which part is next', () {
    final check = _check({
      HardwareTest.values.first: TestOutcome.skipped,
    }).copyWith(mode: CheckMode.full);
    expect(check.next, HardwareTest.values[1]);
    expect(check.copyWith(mode: CheckMode.manual).next, isNull);
    expect(_check({}).next, isNull);
  });

  test('faults are counted in words', () {
    expect(DeviceCheck.faultCount(1), '1 fault');
    expect(DeviceCheck.faultCount(3), '3 faults');
  });
}
