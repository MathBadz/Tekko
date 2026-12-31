// Tekko's face follows the check, and never celebrates early.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/models/check_mode.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/ui/core/tekko_mascot.dart';

import '../support/app_harness.dart';
import '../support/fake_platform.dart';

MascotMood _mood(WidgetTester tester) =>
    tester.widget<TekkoMascot>(find.byType(TekkoMascot)).mood;

void main() {
  late FakePlatform platform;

  setUp(() => platform = useFakePhone());

  testWidgets('Tekko greets on the agree and start screens', (tester) async {
    await startApp(tester, platform, agreeToTerms: false);
    expect(_mood(tester), MascotMood.ready);
    await agree(tester);
    expect(_mood(tester), MascotMood.ready);
  });

  testWidgets('the report stays ready while tests are missing', (tester) async {
    await startWith(tester, platform, CheckMode.full, {
      HardwareTest.pixels: TestOutcome.passed,
    });
    await open(tester, 'View report so far');
    expect(_mood(tester), MascotMood.ready);
  });

  testWidgets('Tekko keeps fidgeting after it has said hello', (tester) async {
    await startApp(tester, platform);
    expect(tester.hasRunningAnimations, isFalse);
    for (var act = 0; act < 4; act++) {
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Tekko holds still when the phone asks for less motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await startApp(tester, platform);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a fault worries Tekko', (tester) async {
    await startWith(tester, platform, CheckMode.full, {
      HardwareTest.earpiece: TestOutcome.failed,
    });
    await open(tester, 'View report so far');
    expect(_mood(tester), MascotMood.worried);
  });

  testWidgets('a finished check without faults makes Tekko happy', (
    tester,
  ) async {
    await startWith(tester, platform, CheckMode.basic, {
      for (final test in CheckMode.basic.tests) test: TestOutcome.passed,
    });
    await open(tester, 'View report');
    expect(_mood(tester), MascotMood.happy);
  });

  testWidgets('the report headline fits beside Tekko on a small phone', (
    tester,
  ) async {
    await startWith(tester, platform, CheckMode.full, {
      HardwareTest.pixels: TestOutcome.passed,
    });
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await open(tester, 'View report so far');
    expect(tester.takeException(), isNull);
    expect(find.byType(TekkoMascot), findsOneWidget);
  });
}
