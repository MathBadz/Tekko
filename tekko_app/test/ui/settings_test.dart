// The Settings page: theme, report name, saved checks, and feedback.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/app_links.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/ui/core/app_scope.dart';
import 'package:tekko_app/ui/features/home/home_screen.dart';

import '../support/app_harness.dart';
import '../support/fake_platform.dart';

void main() {
  late FakePlatform platform;

  setUp(() => platform = useFakePhone());

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  AppScope scopeOf(WidgetTester tester) =>
      AppScope.of(tester.element(find.byType(HomeScreen, skipOffstage: false)));

  Brightness brightnessOf(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

  testWidgets('the theme can be fixed to dark and back', (tester) async {
    await startApp(tester, platform);
    await openSettings(tester);
    expect(brightnessOf(tester), Brightness.light);
    await open(tester, 'Dark');
    expect(brightnessOf(tester), Brightness.dark);
    await open(tester, 'System');
    expect(brightnessOf(tester), Brightness.light);
  });

  testWidgets('the shop name goes on a shared report', (tester) async {
    await startApp(tester, platform);
    await openSettings(tester);
    await tester.enterText(find.byType(TextField), 'Corner Repairs');
    await tester.pageBack();
    await tester.pumpAndSettle();
    scopeOf(tester).checks.record(HardwareTest.pixels, TestOutcome.passed);
    await open(tester, 'Manual check');
    await open(tester, 'View report');
    await open(tester, 'Share report');
    expect(platform.sharedText, contains('Checked by Corner Repairs'));
  });

  testWidgets('past checks are deleted only after confirming', (tester) async {
    await startApp(tester, platform);
    final checks = scopeOf(tester).checks
      ..record(HardwareTest.pixels, TestOutcome.passed)
      ..startNewCheck();
    await openSettings(tester);
    expect(find.text('1 saved'), findsOneWidget);
    await open(tester, 'Delete past checks');
    await open(tester, 'Cancel');
    expect(checks.history, hasLength(1));
    await open(tester, 'Delete past checks');
    await open(tester, 'Delete');
    expect(checks.history, isEmpty);
    expect(find.text('None saved'), findsOneWidget);
  });

  testWidgets('feedback opens a draft that names the version', (tester) async {
    await startApp(tester, platform);
    await openSettings(tester);
    await open(tester, 'Send feedback');
    expect(platform.openedLinks, hasLength(1));
    expect(
      platform.openedLinks.single,
      startsWith('mailto:${AppLinks.feedbackEmail}?subject='),
    );
    expect(platform.openedLinks.single, contains('1.3.0'));
    expect(find.text('Version 1.3.0'), findsOneWidget);
  });

  testWidgets('without a mail app, the address is shown', (tester) async {
    platform.opensLinks = false;
    await startApp(tester, platform);
    await openSettings(tester);
    await open(tester, 'Send feedback');
    expect(find.textContaining(AppLinks.feedbackEmail), findsOneWidget);
  });

  testWidgets('Settings fits a small phone with large text', (tester) async {
    await startApp(tester, platform);
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await openSettings(tester);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Version 1.3.0'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
