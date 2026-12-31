// Settings survive a restart, and feedback drafts are written correctly.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/data/repositories/settings_repository.dart';
import 'package:tekko_app/domain/app_links.dart';
import 'package:tekko_app/domain/legal/legal_document.dart';
import 'package:tekko_app/domain/models/app_settings.dart';

void main() {
  late Directory directory;

  setUp(() => directory = Directory.systemTemp.createTempSync('tekko'));
  tearDown(() => directory.deleteSync(recursive: true));

  SettingsRepository open() => SettingsRepository(directory: directory.path);

  test('choices are still there after a restart', () async {
    final first = open()
      ..setTheme(ThemeChoice.dark)
      ..setShopName('  Corner Repairs  ');
    await first.flush();
    final second = open();
    await second.load();
    expect(second.settings.theme, ThemeChoice.dark);
    expect(second.settings.shopName, 'Corner Repairs');
  });

  test('agreeing to the terms is remembered', () async {
    final first = open();
    expect(first.hasAgreed, isFalse);
    first.acceptTerms();
    await first.flush();
    final second = open();
    await second.load();
    expect(second.hasAgreed, isTrue);
  });

  test('newer terms have to be agreed to again', () async {
    File(
      '${directory.path}/settings.json',
    ).writeAsStringSync('{"acceptedTerms": ${LegalConfig.version - 1}}');
    final settings = open();
    await settings.load();
    expect(settings.hasAgreed, isFalse);
  });

  test('an unreadable file is set aside and the defaults are used', () async {
    final file = File('${directory.path}/settings.json')
      ..writeAsStringSync('not json');
    final settings = open();
    await settings.load();
    expect(settings.settings.theme, ThemeChoice.system);
    expect(file.existsSync(), isFalse);
    expect(File('${file.path}.unreadable').existsSync(), isTrue);
  });

  test('a theme this version does not know follows the phone', () {
    expect(AppSettings.fromJson({'theme': 'sepia'}).theme, ThemeChoice.system);
  });

  test('a feedback draft writes spaces so mail apps can read them', () {
    final link = feedbackLink(
      appVersion: null,
      deviceName: 'Google Pixel 8',
      osLabel: 'Android 16',
    );
    expect(link, contains('subject=Tekko%20feedback'));
    expect(link, contains('Google%20Pixel%208%2C%20Android%2016'));
    expect(link, isNot(contains('+')));
  });
}
