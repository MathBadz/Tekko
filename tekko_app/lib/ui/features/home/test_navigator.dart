// Opens test screens, one at a time or as a guided check.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/camera.dart';
import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/test_scaffold.dart';
import '../battery/battery_test_screen.dart';
import '../camera_tests/camera_test_screen.dart';
import '../camera_tests/flash_test_screen.dart';
import '../charging/charging_test_screen.dart';
import '../controls/biometric_test_screen.dart';
import '../controls/buttons_test_screen.dart';
import '../controls/motion_test_screen.dart';
import '../controls/proximity_test_screen.dart';
import '../memory_tests/ram_test_screen.dart';
import '../memory_tests/storage_test_screen.dart';
import '../radio_tests/gps_test_screen.dart';
import '../radio_tests/nfc_test_screen.dart';
import '../radio_tests/sim_test_screen.dart';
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
  HardwareTest.rearCamera => CameraTestScreen(
    facing: CameraFacing.back,
    guided: guided,
  ),
  HardwareTest.frontCamera => CameraTestScreen(
    facing: CameraFacing.front,
    guided: guided,
  ),
  HardwareTest.flash => FlashTestScreen(guided: guided),
  HardwareTest.buttons => ButtonsTestScreen(guided: guided),
  HardwareTest.proximity => ProximityTestScreen(guided: guided),
  HardwareTest.motion => MotionTestScreen(guided: guided),
  HardwareTest.biometrics => BiometricTestScreen(guided: guided),
  HardwareTest.wifi => WifiTestScreen(guided: guided),
  HardwareTest.bluetooth => BluetoothTestScreen(guided: guided),
  HardwareTest.sim => SimTestScreen(guided: guided),
  HardwareTest.gps => GpsTestScreen(guided: guided),
  HardwareTest.nfc => NfcTestScreen(guided: guided),
  HardwareTest.ram => RamTestScreen(guided: guided),
  HardwareTest.storage => StorageTestScreen(guided: guided),
  HardwareTest.battery => BatteryTestScreen(guided: guided),
  HardwareTest.chargingPort => ChargingTestScreen(guided: guided),
};

const _fadeIn = Duration(milliseconds: 220);
const _fadeOut = Duration(milliseconds: 120);

PageRoute<T> _fadeRoute<T>(Widget screen) => PageRouteBuilder<T>(
  pageBuilder: (_, _, _) => screen,
  transitionDuration: _fadeIn,
  reverseTransitionDuration: _fadeOut,
  transitionsBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

/// Answers once the screen is gone and has let go of its hardware. Opening the
/// next test sooner would let the last one release what the new one just took.
Future<bool?> openTest(
  BuildContext context,
  HardwareTest test, {
  GuidedStep? guided,
}) async {
  final screen = _screenFor(test, guided);
  // Steps of a guided check fade into each other; a single test opens as usual.
  final route = guided == null
      ? MaterialPageRoute<bool>(builder: (_) => screen)
      : _fadeRoute<bool>(screen);
  final isFinished = await Navigator.of(context).push(route);
  await route.completed;
  return isFinished;
}

/// Runs every planned test that has no result yet, then opens the report. Going
/// back pauses the check; starting again continues from the same test.
Future<void> runGuidedCheck(BuildContext context) async {
  final navigator = Navigator.of(context);
  final checks = AppScope.of(context).checks;
  final tests = checks.current.planned;
  // A blank page under every test, so the menu never shows between two of them.
  final backdrop = _fadeRoute<void>(
    const PopScope(canPop: false, child: Scaffold()),
  );
  unawaited(navigator.push(backdrop));
  for (final (index, test) in tests.indexed) {
    if (checks.current.results.containsKey(test)) continue;
    final isFinished = await openTest(
      context,
      test,
      guided: GuidedStep(index + 1, tests.length),
    );
    if (!context.mounted) return;
    if (isFinished != true) {
      if (backdrop.isCurrent) navigator.pop();
      return;
    }
  }
  await navigator.pushReplacement(
    MaterialPageRoute<void>(builder: (_) => const ReportScreen()),
  );
}
