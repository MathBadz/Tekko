// The website and the app must say the same thing, and the claims must hold.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/data/services/latency_service.dart';
import 'package:tekko_app/domain/app_links.dart';
import 'package:tekko_app/domain/legal/legal_document.dart';
import 'package:tekko_app/domain/legal/privacy_policy.dart';
import 'package:tekko_app/domain/legal/terms_of_use.dart';

String _textOf(LegalDocument document) =>
    [for (final section in document.sections) ...section.paragraphs].join('\n');

void main() {
  for (final (document, page) in [
    (privacyPolicy, '../landing/privacy.html'),
    (termsOfUse, '../landing/terms.html'),
  ]) {
    test('$page matches the ${document.title.toLowerCase()} in the app', () {
      final html = File(page).readAsStringSync();
      for (final section in document.sections) {
        expect(html, contains('<h2>${section.heading}</h2>'));
        for (final paragraph in section.paragraphs) {
          expect(html, contains('<p>$paragraph</p>'));
        }
      }
      expect(html, contains('Last updated ${LegalConfig.updated}'));
    });
  }

  test('the policy names the host the app really contacts', () {
    expect(_textOf(privacyPolicy), contains(LatencyConfig.internetHost));
    expect(_textOf(privacyPolicy), contains(AppLinks.feedbackEmail));
  });

  test('cloud backup stays off, as the policy says', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
  });
}
