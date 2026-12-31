// The next part on the map, what is left per side, and the report's summary.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/models/check_mode.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/ui/core/tekko_theme.dart';
import 'package:tekko_app/ui/features/battery/capacity_bar.dart';
import 'package:tekko_app/ui/features/home/home_screen.dart';

import '../support/app_harness.dart';
import '../support/fake_platform.dart';

void main() {
  late FakePlatform platform;

  setUp(() => platform = useFakePhone());

  testWidgets('a guided check marks only the part that is next', (
    tester,
  ) async {
    await startWith(tester, platform, CheckMode.full, {
      HardwareTest.pixels: TestOutcome.passed,
      HardwareTest.earpiece: TestOutcome.failed,
    });
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Next: ${HardwareTest.touch.label}'), findsOneWidget);
    expect(find.textContaining('1 fault'), findsOneWidget);
    for (final left in ['9 left', '4 left', '10 left']) {
      expect(find.text(left), findsOneWidget);
    }
  });

  testWidgets('the menu stays hidden between guided tests', (tester) async {
    await startApp(tester, platform);
    await open(tester, 'Full check');
    await tester.tap(find.text('Skip'));
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(HomeScreen), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(
      find.text('Test 2 of ${HardwareTest.values.length}'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a manual check has no next part', (tester) async {
    await startWith(tester, platform, CheckMode.manual, {
      HardwareTest.pixels: TestOutcome.passed,
    });
    expect(find.text('Next'), findsNothing);
    expect(find.textContaining('Next:'), findsNothing);
  });

  testWidgets('the report keeps Share in view and counts in words', (
    tester,
  ) async {
    await startWith(tester, platform, CheckMode.full, {
      HardwareTest.pixels: TestOutcome.passed,
      HardwareTest.touch: TestOutcome.passed,
      HardwareTest.multiTouch: TestOutcome.passed,
      HardwareTest.refreshRate: TestOutcome.passed,
      HardwareTest.speakers: TestOutcome.skipped,
      HardwareTest.earpiece: TestOutcome.failed,
      HardwareTest.microphone: TestOutcome.passed,
    });
    await open(tester, 'View report so far');
    expect(find.text('Share report').hitTestable(), findsOneWidget);
    expect(find.text('All 4 passed'), findsOneWidget);
    expect(
      find.text('1 passed  ·  1 fault  ·  1 skipped  ·  2 left'),
      findsOneWidget,
    );
  });

  testWidgets('a basic check only counts its own tests as left', (
    tester,
  ) async {
    await startWith(tester, platform, CheckMode.basic, {
      HardwareTest.microphone: TestOutcome.passed,
    });
    await open(tester, 'View report so far');
    expect(find.text('1 passed  ·  2 left'), findsOneWidget);
  });

  testWidgets('the map and report fit a small phone with large text', (
    tester,
  ) async {
    await startWith(tester, platform, CheckMode.full, {
      HardwareTest.pixels: TestOutcome.passed,
      HardwareTest.buttons: TestOutcome.passed,
      HardwareTest.earpiece: TestOutcome.failed,
      HardwareTest.speakers: TestOutcome.skipped,
    });
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await open(tester, 'View report so far');
    await tester.scrollUntilVisible(
      find.text('Not tested'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a healthy battery shows where replacement starts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TekkoTheme.light(),
        home: const Scaffold(body: CapacityBar(percent: 92, isWorn: false)),
      ),
    );
    expect(find.text('Usually replaced below 80%'), findsOneWidget);
  });
}
