// Walks through the main screens with a fake phone.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/app.dart';
import 'package:tekko_app/domain/diagnostics/diagnostics_config.dart';
import 'package:tekko_app/domain/models/battery.dart';
import 'package:tekko_app/domain/models/check_mode.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/integrity.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/ui/core/app_scope.dart';
import 'package:tekko_app/ui/core/part_map/part_map.dart';
import 'package:tekko_app/ui/features/home/home_screen.dart';
import 'package:tekko_app/ui/features/screen_tests/touch_test_screen.dart';

import '../support/app_harness.dart';
import '../support/fake_checks.dart';
import '../support/fake_platform.dart';

/// Skips every step of a guided check of [total] tests.
Future<void> skipThrough(WidgetTester tester, int total) async {
  for (var i = 1; i <= total; i++) {
    // Some screens animate forever, so settle by time instead: once for the
    // last screen to close, and once for the next to open.
    for (var turn = 0; turn < 2; turn++) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(find.text('Test $i of $total'), findsOneWidget);
    await tester.tap(find.text('Skip').last);
  }
  // Once for the last test to close, and once for the report to open.
  for (var turn = 0; turn < 2; turn++) {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  late FakePlatform platform;

  setUp(() => platform = useFakePhone());

  Future<void> start(WidgetTester tester) => startApp(tester, platform);

  testWidgets('home asks what to check before showing any part', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Google Pixel 8'), findsOneWidget);
    expect(find.text('What do you want to check?'), findsOneWidget);
    for (final mode in CheckMode.values) {
      expect(find.text(mode.label), findsOneWidget);
    }
    expect(find.text('Vibration'), findsNothing);
  });

  testWidgets('a manual check shows the parts, and the choice can change', (
    tester,
  ) async {
    await start(tester);
    await open(tester, 'Manual check');
    expect(find.text('Earpiece'), findsOneWidget);
    expect(find.textContaining('0 of 25 tested'), findsOneWidget);
    // The mode's name opens the choice again.
    await open(tester, 'Manual check');
    expect(find.text('What do you want to check?'), findsOneWidget);
    await open(tester, 'Keep Manual check');
    expect(find.text('Earpiece'), findsOneWidget);
  });

  testWidgets('the whole drawing shows above the button on a short phone', (
    tester,
  ) async {
    await start(tester);
    tester.view
      ..physicalSize = const Size(1080, 2280)
      ..padding = const FakeViewPadding(top: 96);
    // A check under way puts two buttons under the drawing, the tallest case.
    AppScope.of(tester.element(find.byType(HomeScreen))).checks
      ..setMode(CheckMode.full)
      ..record(HardwareTest.pixels, TestOutcome.failed);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(PartMap)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(FilledButton)).top),
    );
  });

  testWidgets('a basic check runs ten tests and says what it left out', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Basic check'));
    await skipThrough(tester, CheckMode.basic.tests.length);
    expect(find.text('No faults so far, 10 not tested'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Not in the basic check'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets('a verdict is recorded and shown on the phone', (tester) async {
    await start(tester);
    await openTest(tester, HardwareTest.vibration);
    await tester.tap(find.text('Vibrate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fail'));
    await tester.pumpAndSettle();
    expect(platform.calls, contains('vibrate'));
    expect(find.text('Fail'), findsOneWidget);
    expect(find.textContaining('1 fault'), findsOneWidget);
  });

  testWidgets('Pass stays off until there is something to judge', (
    tester,
  ) async {
    await start(tester);
    await openTest(tester, HardwareTest.speakers);
    // Buttons with icons are a subtype, which matching by exact type misses.
    FilledButton pass() => tester.widget(
      find.ancestor(
        of: find.text('Pass'),
        matching: find.bySubtype<FilledButton>(),
      ),
    );
    expect(pass().onPressed, isNull);
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.text('Play').at(i));
      await tester.pump();
      await tester.tap(find.text('Play').at(i));
      await tester.pump();
      // Longer than any tone, so its button reads "Play" again.
      await tester.pump(const Duration(seconds: 7));
    }
    expect(pass().onPressed, isNotNull);
  });

  testWidgets('the full check can be skipped through to a report', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Full check'));
    final total = HardwareTest.values.length;
    await skipThrough(tester, total);
    expect(find.text('No faults so far, $total not tested'), findsWidgets);
  });

  testWidgets('phone details are grouped in tabs and can be shared', (
    tester,
  ) async {
    await start(tester);
    await open(tester, 'Phone details');
    expect(find.text('Mali-G715'), findsOneWidget);
    expect(find.text('1 × Cortex-A55'), findsOneWidget);
    await tester.tap(find.text('Battery'));
    await tester.pumpAndSettle();
    expect(find.text('4.12 V'), findsOneWidget);
    await tester.tap(find.byTooltip('Share details'));
    await tester.pumpAndSettle();
    expect(platform.sharedText, contains('Voltage: 4.12 V'));
    // Closing the page stops its refresh timer.
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  for (final test in [HardwareTest.ram, HardwareTest.storage]) {
    testWidgets('the ${test.label} test can be run and passed', (tester) async {
      await start(tester);
      await openTest(tester, test);
      await tester.ensureVisible(find.text('Start'));
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(find.text('No faults found'), findsOneWidget);
      await tester.tap(find.text('Pass'));
      await tester.pumpAndSettle();
      expect(find.text('Pass'), findsOneWidget);
    });
  }

  testWidgets('a RAM test that found faults cannot be passed', (tester) async {
    await tester.pumpWidget(
      TekkoApp(
        platform: platform,
        latency: const FakeLatency(),
        memoryCheck: const FakeMemoryCheck(
          result: IntegrityResult(
            testedBytes: 1000000000,
            wrongWords: 3,
            took: Duration(seconds: 3),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await agree(tester);
    await openTest(tester, HardwareTest.ram);
    await tester.ensureVisible(find.text('Start'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Data did not come back as written'), findsOneWidget);
    final pass = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Pass'),
        matching: find.bySubtype<FilledButton>(),
      ),
    );
    expect(pass.onPressed, isNull);
  });

  testWidgets('the battery test shows health and measures a load', (
    tester,
  ) async {
    await start(tester);
    await openTest(tester, HardwareTest.battery);
    // 2660 mAh at 76% is 3500 mAh when full, 70% of 5000.
    expect(find.text('70%'), findsOneWidget);
    expect(find.textContaining('Below 80%'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Start load test'), 200);
    await tester.tap(find.text('Start load test'));
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);
    for (var i = 0; i < 60; i++) {
      await tester.pump(DiagnosticsConfig.batteryRefresh);
    }
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Power drawn'), 200);
    expect(find.text('3.9 W'), findsWidgets);
    expect(platform.calls, contains('keepAwake.false'));
    await tester.tap(find.text('Pass'));
    await tester.pumpAndSettle();
    expect(find.text('Pass'), findsOneWidget);
  });

  Future<void> startLoad(WidgetTester tester) async {
    await start(tester);
    await openTest(tester, HardwareTest.battery);
    await tester.scrollUntilVisible(find.text('Start load test'), 200);
    await tester.tap(find.text('Start load test'));
    await tester.pump(DiagnosticsConfig.batteryRefresh);
  }

  testWidgets('the load test can be stopped', (tester) async {
    await startLoad(tester);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Start load test'), findsOneWidget);
    expect(platform.calls.last, 'keepAwake.false');
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('plugging in the charger stops the load test', (tester) async {
    await startLoad(tester);
    platform.isPlugged = true;
    await tester.pump(DiagnosticsConfig.batteryRefresh);
    await tester.pumpAndSettle();
    expect(
      find.text('Charger plugged in, so the load test stopped.'),
      findsOneWidget,
    );
    expect(platform.calls.last, 'keepAwake.false');
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('the load test waits for the charger to be unplugged', (
    tester,
  ) async {
    platform.isPlugged = true;
    await start(tester);
    await openTest(tester, HardwareTest.battery);
    await tester.scrollUntilVisible(find.text('Start load test'), 200);
    expect(
      find.text('Unplug the charger to run the load test.'),
      findsOneWidget,
    );
    final button = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Start load test'),
        matching: find.bySubtype<OutlinedButton>(),
      ),
    );
    expect(button.onPressed, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('a battery Android calls faulty cannot be passed', (
    tester,
  ) async {
    platform.batteryHealth = BatteryHealth.dead;
    await start(tester);
    await openTest(tester, HardwareTest.battery);
    final pass = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Pass'),
        matching: find.bySubtype<FilledButton>(),
      ),
    );
    expect(pass.onPressed, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('live stats update while the page is open', (tester) async {
    await start(tester);
    await open(tester, 'Live stats');
    expect(find.text('63%'), findsOneWidget);
    await tester.pump(DiagnosticsConfig.liveRefresh);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('2.0 MB/s'), 200);
    expect(find.text('Uploading 50 KB/s'), findsOneWidget);
    // Closing the page stops its timer.
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('the report can be shared', (tester) async {
    await start(tester);
    await openTest(tester, HardwareTest.vibration);
    await tester.tap(find.text('Fail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View report'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Share report'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share report'));
    await tester.pumpAndSettle();
    expect(platform.sharedText, contains('Vibration: Fail'));
  });

  testWidgets('painting the whole screen completes the touch test', (
    tester,
  ) async {
    await start(tester);
    await openTest(tester, HardwareTest.touch);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    final size = tester.getSize(find.byType(TouchCanvas));
    final gesture = await tester.startGesture(Offset.zero);
    for (var y = 5.0; y < size.height; y += 15) {
      await gesture.moveTo(Offset(0, y));
      await gesture.moveTo(Offset(size.width - 1, y));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(TouchCanvas), findsNothing);
    expect(find.text('Pass'), findsOneWidget);
  });

  testWidgets('two back swipes stop the touch test', (tester) async {
    await start(tester);
    await openTest(tester, HardwareTest.touch);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Swipe back to stop'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Swipe back again to stop'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TouchCanvas), findsNothing);
    expect(find.textContaining('squares did not respond'), findsOneWidget);
  });

  testWidgets('screens fit a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      TekkoApp(platform: platform, latency: const FakeLatency()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'agree screen');
    await agree(tester);
    for (final label in ['Phone details', 'Live stats', 'Benchmark']) {
      await open(tester, label);
      expect(tester.takeException(), isNull, reason: label);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    for (final test in [
      HardwareTest.speakers,
      HardwareTest.bluetooth,
      HardwareTest.ram,
      HardwareTest.storage,
      HardwareTest.battery,
    ]) {
      await openTest(tester, test);
      expect(tester.takeException(), isNull, reason: test.label);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
