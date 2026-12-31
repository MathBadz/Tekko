// Colours, type, and component styles. Widgets take every colour from here.

import 'package:flutter/material.dart';

abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 40.0;

  /// Keeps lines readable on tablets.
  static const maxContentWidth = 640.0;

  static const cardRadius = BorderRadius.all(Radius.circular(16));
}

@immutable
class TekkoColors extends ThemeExtension<TekkoColors> {
  const TekkoColors({
    required this.ground,
    required this.surface,
    required this.ink,
    required this.inkMuted,
    required this.line,
    required this.outline,
    required this.accent,
    required this.onAccent,
    required this.pass,
    required this.fail,
    required this.faultTint,
    required this.partFill,
    required this.leader,
    required this.mat,
    required this.matLine,
    required this.matAccent,
    required this.warn,
  });

  static const light = TekkoColors(
    ground: Color(0xFFEEF1F3),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF101820),
    inkMuted: Color(0xFF4F5D68),
    line: Color(0xFFDFE5E9),
    outline: Color(0xFFB9C4CC),
    accent: Color(0xFF1D4ED8),
    onAccent: Color(0xFFFFFFFF),
    pass: Color(0xFF12713F),
    fail: Color(0xFFB8261A),
    faultTint: Color(0xFFFBE3E0),
    partFill: Color(0xFFF3F6F8),
    leader: Color(0xFF8795A0),
    mat: _mat,
    matLine: _matLine,
    matAccent: _matAccent,
    warn: Color(0xFF8A5300),
  );

  static const dark = TekkoColors(
    ground: Color(0xFF0F1317),
    surface: Color(0xFF1A2026),
    ink: Color(0xFFE8EDF1),
    inkMuted: Color(0xFF9AA7B2),
    line: Color(0xFF2A333B),
    outline: Color(0xFF46525C),
    accent: Color(0xFF8AB0FF),
    onAccent: Color(0xFF0F1317),
    pass: Color(0xFF5FCB8B),
    fail: Color(0xFFFF8A8F),
    faultTint: Color(0xFF3D2527),
    partFill: Color(0xFF232B33),
    leader: Color(0xFF66737F),
    mat: _mat,
    matLine: _matLine,
    matAccent: _matAccent,
    warn: Color(0xFFF2B45A),
  );

  // The full-screen tests look the same in both themes.
  static const _mat = Color(0xFF101820);
  static const _matLine = Color(0xFF33414D);
  static const _matAccent = Color(0xFF8AB0FF);

  final Color ground;
  final Color surface;
  final Color ink;
  final Color inkMuted;
  final Color line;

  /// Edges inside the phone drawing and around inputs.
  final Color outline;

  /// Main actions, links, and the part still to test.
  final Color accent;
  final Color onAccent;
  final Color pass;
  final Color fail;

  /// Behind a part that failed.
  final Color faultTint;

  /// Screen and boards inside the phone drawing.
  final Color partFill;

  /// Lines from a part to its name.
  final Color leader;

  /// Background, guides, and marks of the full-screen tests.
  final Color mat;
  final Color matLine;
  final Color matAccent;

  /// A reading worth a second look that is not yet a verdict.
  final Color warn;

  @override
  TekkoColors copyWith() => this;

  @override
  TekkoColors lerp(TekkoColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension TekkoThemeContext on BuildContext {
  TekkoColors get colors => Theme.of(this).extension<TekkoColors>()!;
  TextTheme get type => Theme.of(this).textTheme;

  /// Fixed-width figures for readings and counts.
  TextStyle get figures => TekkoTheme.figures(colors.ink);
}

abstract final class TekkoTheme {
  static const _text = 'Archivo';
  static const _mono = 'SplineSansMono';
  static const _radius = BorderRadius.all(Radius.circular(12));
  static const _buttonSize = Size(64, 52);

  static ThemeData light() => _build(TekkoColors.light, Brightness.light);
  static ThemeData dark() => _build(TekkoColors.dark, Brightness.dark);

  static TextStyle figures(Color color) =>
      _style(_mono, 13, FontWeight.w500, color);

  static ThemeData _build(TekkoColors colors, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.accent,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
        ).copyWith(
          primary: colors.accent,
          onPrimary: colors.onAccent,
          secondary: colors.accent,
          surface: colors.ground,
          onSurface: colors.ink,
          onSurfaceVariant: colors.inkMuted,
          outline: colors.outline,
          outlineVariant: colors.line,
          error: colors.fail,
        );
    final text = _textTheme(colors);
    const shape = RoundedRectangleBorder(borderRadius: _radius);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: _radius,
          borderSide: BorderSide(color: color, width: width),
        );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: _text,
      textTheme: text,
      scaffoldBackgroundColor: colors.ground,
      extensions: [colors],
      dividerTheme: DividerThemeData(
        color: colors.line,
        space: 1,
        thickness: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.ground,
        foregroundColor: colors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _buttonSize,
          shape: shape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _buttonSize,
          shape: shape,
          backgroundColor: colors.surface,
          foregroundColor: colors.ink,
          side: BorderSide(color: colors.outline),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.accent,
          minimumSize: const Size(48, 48),
          textStyle: text.labelMedium,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(text.labelMedium),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.surface
                : colors.line,
          ),
          foregroundColor: WidgetStatePropertyAll(colors.ink),
          side: WidgetStatePropertyAll(BorderSide(color: colors.line)),
          shape: const WidgetStatePropertyAll(shape),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: border(colors.outline),
        enabledBorder: border(colors.outline),
        focusedBorder: border(colors.accent, 2),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.ink,
        unselectedLabelColor: colors.inkMuted,
        indicatorColor: colors.accent,
        dividerColor: colors.line,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.accent,
        linearTrackColor: colors.line,
      ),
    );
  }

  // The fonts are variable, so every style also sets the weight axis. Without
  // it a variable font draws at its default weight whatever fontWeight says.
  static TextStyle _style(
    String family,
    double size,
    FontWeight weight,
    Color color, {
    double height = 1.4,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    height: height,
    color: color,
  );

  static TextTheme _textTheme(TekkoColors colors) {
    TextStyle heading(double size, double height) => _style(
      _text,
      size,
      FontWeight.w600,
      colors.ink,
      height: height,
    ).copyWith(letterSpacing: size * -0.01);
    TextStyle body(double size, FontWeight weight, [Color? color]) =>
        _style(_text, size, weight, color ?? colors.ink);
    // Every slot is set, so no Material widget falls back to another face.
    return TextTheme(
      // Large readings: fixed-width digits keep numbers aligned.
      displayLarge: _style(_mono, 56, FontWeight.w500, colors.ink, height: 1),
      displayMedium: heading(45, 1.1),
      displaySmall: heading(36, 1.12),
      headlineLarge: heading(32, 1.15),
      headlineMedium: heading(28, 1.15),
      headlineSmall: heading(24, 1.2),
      titleLarge: heading(20, 1.25),
      titleMedium: body(16, FontWeight.w600),
      titleSmall: body(14, FontWeight.w600),
      bodyLarge: body(16, FontWeight.w400),
      bodyMedium: body(14, FontWeight.w400, colors.inkMuted),
      bodySmall: body(13, FontWeight.w400, colors.inkMuted),
      labelLarge: body(16, FontWeight.w600),
      labelMedium: body(14, FontWeight.w500),
      labelSmall: body(12, FontWeight.w500),
    );
  }
}
