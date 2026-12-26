// Walks through the camera, button, sensor, and radio tests with a fake phone.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/data/services/platform_service.dart';
import 'package:tekko_app/domain/diagnostics/diagnostics_config.dart';
import 'package:tekko_app/domain/models/battery.dart';
import 'package:tekko_app/domain/models/biometric.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/phone_button.dart';
import 'package:tekko_app/domain/models/radios.dart';
import 'package:tekko_app/domain/models/sensors.dart';

import '../support/app_harness.dart';
import '../support/fake_platform.dart';

void main() {
  late FakePlatform platform;

  setUp(() => platform = useFakePhone());

  Future<void> start(WidgetTester tester, HardwareTest test) async {
    await startApp(tester, platform);
    await openTest(tester, test);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('a rear camera passes only after a photo', (tester) async {
    await start(tester, HardwareTest.rearCamera);
    expect(platform.calls, contains('openCamera.0'));
    expect(canPass(tester), isFalse);
    await open(tester, 'Take photo');
    expect(find.text('4032 × 3024, 12.2 MP'), findsOneWidget);
    expect(canPass(tester), isTrue);
    await open(tester, 'Camera 2');
    expect(platform.calls, contains('openCamera.2'));
    await leave(tester);
    expect(platform.calls.last, 'closeCamera');
  });

  testWidgets('the front test opens the front camera', (tester) async {
    await start(tester, HardwareTest.frontCamera);
    expect(platform.calls, contains('openCamera.1'));
    await leave(tester);
  });

  testWidgets('a refused camera says why and cannot pass', (tester) async {
    platform.permission = PermissionState.denied;
    await start(tester, HardwareTest.rearCamera);
    expect(find.textContaining('needs the camera'), findsOneWidget);
    expect(canPass(tester), isFalse);
    await leave(tester);
  });

  testWidgets('the flash is switched off on leaving', (tester) async {
    await start(tester, HardwareTest.flash);
    expect(canPass(tester), isFalse);
    await open(tester, 'Turn flash on');
    expect(canPass(tester), isTrue);
    await leave(tester);
    expect(platform.calls.last, 'flash.false');
  });

  testWidgets('all three buttons have to answer', (tester) async {
    await start(tester, HardwareTest.buttons);
    expect(find.text('Not pressed yet'), findsNWidgets(3));
    platform.pressed = {PhoneButton.volumeUp, PhoneButton.volumeDown};
    await tester.pump(DiagnosticsConfig.watchRefresh);
    await tester.pumpAndSettle();
    expect(find.text('Pressed'), findsNWidgets(2));
    expect(canPass(tester), isFalse);
    platform.pressed = {...PhoneButton.values};
    await tester.pump(DiagnosticsConfig.watchRefresh);
    await tester.pumpAndSettle();
    expect(find.text('Pressed'), findsNWidgets(3));
    expect(canPass(tester), isTrue);
    await leave(tester);
    expect(platform.calls, containsAll(['stopButtons', 'keepAwake.false']));
  });

  testWidgets('the wiggle check reports lost power', (tester) async {
    platform.isPlugged = true;
    platform.drops = 2;
    await start(tester, HardwareTest.chargingPort);
    expect(find.text('USB port'), findsOneWidget);
    await tester.ensureVisible(find.text('Start wiggle check'));
    await tester.tap(find.text('Start wiggle check'));
    final steps =
        DiagnosticsConfig.wiggleLength.inMilliseconds ~/
        DiagnosticsConfig.watchRefresh.inMilliseconds;
    for (var i = 0; i < steps; i++) {
      await tester.pump(DiagnosticsConfig.watchRefresh);
    }
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Lost power 2 times'), 200);
    expect(platform.calls, contains('stopCharger'));
    await leave(tester);
  });

  testWidgets('wireless charging does not test the port', (tester) async {
    platform.isPlugged = true;
    platform.cable = PowerSource.wireless;
    await start(tester, HardwareTest.chargingPort);
    expect(find.textContaining('wireless charging'), findsOneWidget);
    expect(canPass(tester), isFalse);
    await leave(tester);
  });

  testWidgets('proximity needs to see both near and far', (tester) async {
    platform.traces = const {
      SensorKind.proximity: SensorTrace(
        maxRange: 5,
        values: [5],
        lowest: [5],
        highest: [5],
      ),
    };
    await start(tester, HardwareTest.proximity);
    expect(find.text('Far'), findsOneWidget);
    expect(canPass(tester), isFalse);
    platform.traces = const {
      SensorKind.proximity: SensorTrace(
        maxRange: 5,
        values: [0],
        lowest: [0],
        highest: [5],
      ),
    };
    await tester.pump(DiagnosticsConfig.watchRefresh);
    await tester.pumpAndSettle();
    expect(find.text('Near'), findsOneWidget);
    expect(canPass(tester), isTrue);
    await leave(tester);
    expect(platform.calls.last, 'stopSensors');
  });

  testWidgets('motion passes without a gyroscope the phone never had', (
    tester,
  ) async {
    platform.traces = const {
      SensorKind.accelerometer: SensorTrace(
        maxRange: 40,
        values: [0, 0, 9.8],
        lowest: [-9.6, 0, 0],
        highest: [0, 9.7, 9.8],
      ),
    };
    await start(tester, HardwareTest.motion);
    await tester.scrollUntilVisible(find.textContaining('no gyroscope'), 200);
    expect(canPass(tester), isTrue);
    await leave(tester);
  });

  testWidgets('an accepted finger passes the sensor', (tester) async {
    await start(tester, HardwareTest.biometrics);
    expect(canPass(tester), isFalse);
    await open(tester, 'Try unlock');
    expect(find.text('Accepted'), findsOneWidget);
    expect(canPass(tester), isTrue);
    await leave(tester);
  });

  testWidgets('with nothing enrolled the sensor is not judged', (tester) async {
    platform.biometricState = BiometricState.noneEnrolled;
    await start(tester, HardwareTest.biometrics);
    expect(find.textContaining('No finger or face is set up'), findsOneWidget);
    expect(canPass(tester), isFalse);
    await leave(tester);
  });

  testWidgets('the SIM test lists each slot and the signal', (tester) async {
    await start(tester, HardwareTest.sim);
    expect(find.text('Card detected'), findsOneWidget);
    expect(find.text('No card'), findsOneWidget);
    expect(find.text('Good, 3 of 4, -87 dBm'), findsOneWidget);
    expect(canPass(tester), isTrue);
    await leave(tester);
  });

  testWidgets('a GPS fix can be judged, and the receiver stops', (
    tester,
  ) async {
    await start(tester, HardwareTest.gps);
    expect(find.text('12 s'), findsOneWidget);
    expect(canPass(tester), isTrue);
    await leave(tester);
    expect(platform.calls.last, 'stopGps');
  });

  testWidgets('NFC passes after a card is noticed', (tester) async {
    await start(tester, HardwareTest.nfc);
    expect(canPass(tester), isFalse);
    platform.nfcReading = const NfcStatus(
      isEnabled: true,
      taps: 1,
      kind: 'IsoDep',
    );
    await tester.pump(DiagnosticsConfig.watchRefresh);
    await tester.pumpAndSettle();
    expect(find.text('IsoDep'), findsOneWidget);
    expect(canPass(tester), isTrue);
    await leave(tester);
    expect(platform.calls.last, 'stopNfc');
  });

  testWidgets('the new tests fit a small phone with large text', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    platform.isPlugged = true;
    await startApp(tester, platform);
    // startApp chooses its own screen size, so the small one is set again.
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    await tester.pumpAndSettle();
    for (final test in [
      HardwareTest.rearCamera,
      HardwareTest.frontCamera,
      HardwareTest.flash,
      HardwareTest.buttons,
      HardwareTest.proximity,
      HardwareTest.motion,
      HardwareTest.biometrics,
      HardwareTest.sim,
      HardwareTest.gps,
      HardwareTest.nfc,
      HardwareTest.chargingPort,
    ]) {
      await openTest(tester, test);
      expect(tester.takeException(), isNull, reason: test.label);
      await leave(tester);
    }
    expect(find.byType(AppBar), findsNothing);
  });
}
