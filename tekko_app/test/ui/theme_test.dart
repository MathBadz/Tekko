// Guards the font weights the theme depends on.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/ui/core/tekko_theme.dart';

void main() {
  test('every text style sets the weight of its variable font', () {
    for (final theme in [TekkoTheme.light(), TekkoTheme.dark()]) {
      final text = theme.textTheme;
      for (final style in [
        text.displayLarge,
        text.displayMedium,
        text.displaySmall,
        text.headlineLarge,
        text.headlineMedium,
        text.headlineSmall,
        text.titleLarge,
        text.titleMedium,
        text.titleSmall,
        text.bodyLarge,
        text.bodyMedium,
        text.bodySmall,
        text.labelLarge,
        text.labelMedium,
        text.labelSmall,
      ]) {
        expect(
          style!.fontVariations,
          contains(FontVariation.weight(style.fontWeight!.value.toDouble())),
        );
      }
    }
  });
}
