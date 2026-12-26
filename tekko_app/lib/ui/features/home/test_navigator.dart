// Opens test screens, one at a time or as a guided check.

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/test_scaffold.dart';
import '../battery/battery_test_screen.dart';
import '../memory_tests/ram_test_screen.dart';
import '../memory_tests/storage_test_screen.dart';
import '../report/report_screen.dart';
import '../screen_tests/multi_touch_test_screen.dart';
import '../screen_tests/pixels_test_screen.dart';
import '../screen_tests/refresh_rate_test_screen.dart';
import '../screen_tests/touch_test_screen.dart';
import '../sound_tests/recording_test_screens.dart';
import '../sound_tests/tone_test_screens.dart';
import '../wireless_tests/wireless_test_screens.dart';

Widget _screenFor(HardwareTest test, GuidedStep? guided) => switch (test) {
  HardwareTest.pixels => PixelsTestScreen(guided: guided),
  HardwareTest.touch => TouchTestScreen(guided: guided),
  HardwareTest.multiTouch => MultiTouchTestScreen(guided: guided),
  HardwareTest.refreshRate => RefreshRateTestScreen(guided: guided),
  HardwareTest.speakers => SpeakersTestScreen(guided: guided),
  HardwareTest.earpiece => EarpieceTestScreen(guided: guided),
  HardwareTest.microphone => MicrophoneTestScreen(guided: guided),
  HardwareTest.audioLoop => AudioLoopTestScreen(guided: guided),
  HardwareTest.vibration => VibrationTestScreen(guided: guided),
  HardwareTest.wifi => WifiTestScreen(guided: guided),
  HardwareTest.bluetooth => BluetoothTestScreen(guided: guided),
  HardwareTest.ram => RamTestScreen(guided: guided),
  HardwareTest.storage => StorageTestScreen(guided: guided),
  HardwareTest.battery => BatteryTestScreen(guided: guided),
};

Future<bool?> openTest(
  BuildContext context,
  HardwareTest test, {
  GuidedStep? guided,
}) => Navigator.of(
  context,
).push(MaterialPageRoute<bool>(builder: (_) => _screenFor(test, guided)));

/// Runs every test that has no result yet, then opens the report. Going back
/// pauses the check; starting again continues from the same test.
Future<void> runGuidedCheck(BuildContext context) async {
  final checks = AppScope.of(context).checks;
  const tests = HardwareTest.values;
  for (final (index, test) in tests.indexed) {
    if (checks.current.results.containsKey(test)) continue;
    final isFinished = await openTest(
      context,
      test,
      guided: GuidedStep(index + 1, tests.length),
    );
    if (isFinished != true || !context.mounted) return;
  }
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ReportScreen()));
}
