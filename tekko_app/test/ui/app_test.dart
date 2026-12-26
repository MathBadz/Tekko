// Walks through the main screens with a fake phone.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/app.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/ui/core/test_icons.dart';
import 'package:tekko_app/ui/core/widgets.dart';
import 'package:tekko_app/ui/features/screen_tests/touch_test_screen.dart';

import '../support/fake_platform.dart';

void main() {
  late FakePlatform platform;

  setUp(() {
    platform = FakePlatform();
    // Answers requests to hide the system bars, which full-screen tests wait for.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });
  tearDown(() {
    if (platform.directory.existsSync()) {
      try {
        platform.directory.deleteSync(recursive: true);
      } on FileSystemException {
        // Windows may still hold the last save; the OS clears temp files later.
      }
    }
  });

  Future<void> start(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TekkoApp(platform: platform, latency: const FakeLatency()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('home shows the phone and its tests', (tester) async {
    await start(tester);
    expect(find.text('Google Pixel 8'), findsOneWidget);
    expect(find.text('No tests run yet'), findsOneWidget);
    expect(find.text('Start full check'), findsOneWidget);
  });

  testWidgets('a verdict is recorded and shown on the home screen', (
    tester,
  ) async {
    await start(tester);
    await open(tester, 'Vibration');
    await tester.tap(find.text('Vibrate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fail'));
    await tester.pumpAndSettle();
    expect(platform.calls, contains('vibrate'));
    expect(find.text('Fail'), findsOneWidget);
    final tile = tester.widget<IconTile>(
      find.byWidgetPredicate(
        (widget) =>
            widget is IconTile && widget.icon == HardwareTest.vibration.icon,
      ),
    );
    expect(tile.outcome, TestOutcome.failed);
  });

  testWidgets('Pass stays off until there is something to judge', (
    tester,
  ) async {
    await start(tester);
    await open(tester, 'Speakers');
    // Buttons with icons are a subtype, which matching by exact type misses.
    FilledButton pass() => tester.widget(
      find.ancestor(
        of: find.text('Pass'),
        matching: find.bySubtype<FilledButton>(),
      ),
    );
    expect(pass().onPressed, isNull);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Play').at(i));
      await tester.pump();
      // Longer than any tone, so its button reads "Play" again.
      await tester.pump(const Duration(seconds: 7));
    }
    expect(pass().onPressed, isNotNull);
  });

  testWidgets('the guided check can be skipped through to a report', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Start full check'));
    for (var i = 1; i <= 11; i++) {
      // Some screens animate forever, so settle by time instead.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Test $i of 11'), findsOneWidget);
      await tester.tap(find.text('Skip').last);
    }
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No faults so far, 11 not tested'), findsWidgets);
  });

  testWidgets('the report can be shared', (tester) async {
    await start(tester);
    await open(tester, 'Vibration');
    await tester.tap(find.text('Fail'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View report so far'));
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
    await open(tester, 'Touch coverage');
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
    expect(
      platform.calls,
      containsAllInOrder(['claimScreenEdges.true', 'claimScreenEdges.false']),
    );
    expect(find.text('Pass'), findsOneWidget);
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
    for (final label in ['Speakers', 'Bluetooth', 'Benchmark and heat test']) {
      await open(tester, label);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
