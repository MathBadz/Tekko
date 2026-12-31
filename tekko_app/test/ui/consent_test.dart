// The agreement a fresh install asks for, and the legal texts behind it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/legal/privacy_policy.dart';
import 'package:tekko_app/domain/legal/tekko_licence.dart';
import 'package:tekko_app/domain/legal/terms_of_use.dart';

import '../support/app_harness.dart';
import '../support/fake_platform.dart';

void main() {
  late FakePlatform platform;

  setUp(() => platform = useFakePhone());

  testWidgets('nothing can be checked before agreeing', (tester) async {
    await startApp(tester, platform, agreeToTerms: false);
    expect(find.text('Before you start'), findsOneWidget);
    expect(find.text('What do you want to check?'), findsNothing);
    final screen =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(
      tester.getSize(find.byType(FilledButton)).width,
      greaterThan(screen * 0.8),
    );
    await agree(tester);
    expect(find.text('Before you start'), findsNothing);
    expect(find.text('What do you want to check?'), findsOneWidget);
  });

  testWidgets('the terms and policy can be read before agreeing', (
    tester,
  ) async {
    await startApp(tester, platform, agreeToTerms: false);
    for (final document in [termsOfUse, privacyPolicy]) {
      await open(tester, document.title);
      expect(find.text(document.sections.first.heading), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    expect(find.text('Before you start'), findsOneWidget);
  });

  testWidgets('every legal text can be opened again from Settings', (
    tester,
  ) async {
    await startApp(tester, platform);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    for (final document in [privacyPolicy, termsOfUse, tekkoLicence]) {
      await open(tester, document.title);
      expect(find.text(document.sections.first.heading), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the longest text fits a small phone with large text', (
    tester,
  ) async {
    await startApp(tester, platform, agreeToTerms: false);
    tester.view
      ..physicalSize = const Size(640, 1136)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await open(tester, privacyPolicy.title);
    await tester.scrollUntilVisible(
      find.text(privacyPolicy.sections.last.heading),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });
}
