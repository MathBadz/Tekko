// Starts the app around a fake phone, for tests that walk through screens.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/app.dart';
import 'package:tekko_app/domain/models/check_mode.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/ui/core/app_scope.dart';
import 'package:tekko_app/ui/core/part_map/part_layout.dart';
import 'package:tekko_app/ui/features/home/home_screen.dart';

import 'fake_checks.dart';
import 'fake_platform.dart';

/// A fake phone for each test, removed with its files afterwards.
FakePlatform useFakePhone() {
  final platform = FakePlatform();
  // Answers requests to hide the system bars or hold the screen upright, which
  // some tests wait for.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  addTearDown(() {
    if (!platform.directory.existsSync()) return;
    try {
      platform.directory.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may still hold the last save; the OS clears temp files later.
    }
  });
  return platform;
}

/// Agrees to the terms, which a fresh install asks for first.
Future<void> agree(WidgetTester tester) async {
  await tester.tap(find.text('I agree'));
  await tester.pumpAndSettle();
}

Future<void> startApp(
  WidgetTester tester,
  FakePlatform platform, {
  bool agreeToTerms = true,
}) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    TekkoApp(
      platform: platform,
      latency: const FakeLatency(),
      memoryCheck: const FakeMemoryCheck(),
      storageCheck: const FakeStorageCheck(),
      compute: const FakeCompute(),
    ),
  );
  await tester.pumpAndSettle();
  if (agreeToTerms) await agree(tester);
}

/// Taps something by its words, scrolling to it first.
Future<void> open(WidgetTester tester, String label) async {
  // Rows far down a list are not built until the list is scrolled to them.
  if (find.text(label).evaluate().isEmpty) {
    final list = find.byType(Scrollable).first;
    await tester.drag(list, const Offset(0, 4000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(label), 200, scrollable: list);
  }
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Opens a test from the drawing of the phone, choosing a manual check first
/// when nothing has been chosen.
Future<void> openTest(WidgetTester tester, HardwareTest test) async {
  if (find.text('What do you want to check?').evaluate().isNotEmpty) {
    await open(tester, 'Manual check');
  }
  final spot = PartSpot.of(test);
  await open(tester, spot.face.label);
  await open(tester, spot.name);
}

/// Whether the verdict bar lets the test pass yet.
bool canPass(WidgetTester tester) =>
    tester
        // Buttons with icons are a subtype, which matching by exact type misses.
        .widget<FilledButton>(
          find.ancestor(
            of: find.text('Pass'),
            matching: find.bySubtype<FilledButton>(),
          ),
        )
        .onPressed !=
    null;

/// Starts the app with a check already under way.
Future<void> startWith(
  WidgetTester tester,
  FakePlatform platform,
  CheckMode mode,
  Map<HardwareTest, TestOutcome> outcomes,
) async {
  await startApp(tester, platform);
  final checks = AppScope.of(tester.element(find.byType(HomeScreen))).checks
    ..setMode(mode);
  for (final MapEntry(key: test, value: outcome) in outcomes.entries) {
    checks.record(test, outcome);
  }
  await tester.pumpAndSettle();
}
