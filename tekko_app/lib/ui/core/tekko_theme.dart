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
}

@immutable
class TekkoColors extends ThemeExtension<TekkoColors> {
  const TekkoColors({
    required this.ground,
    required this.surface,
    required this.ink,
    required this.inkMuted,
    required this.line,
    required this.unlit,
    required this.mat,
    required this.matLine,
    required this.onMat,
    required this.onMatMuted,
    required this.link,
    required this.pass,
    required this.fail,
  });

  static const light = TekkoColors(
    ground: Color(0xFFF4F5F2),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF17181A),
    inkMuted: Color(0xFF565A5E),
    line: Color(0xFFDDE0D9),
    unlit: Color(0xFFB4B8B0),
    mat: Color(0xFF17181A),
    matLine: Color(0xFF43464B),
    onMat: Color(0xFFF4F5F2),
    onMatMuted: Color(0xFFB9BDB4),
    link: Color(0xFF4A6300),
    pass: Color(0xFF1F7040),
    fail: Color(0xFFC02B31),
  );

  static const dark = TekkoColors(
    ground: Color(0xFF0E0F10),
    surface: Color(0xFF191B1D),
    ink: Color(0xFFECEEE9),
    inkMuted: Color(0xFFA3A8A0),
    line: Color(0xFF2E3134),
    unlit: Color(0xFF54595F),
    mat: Color(0xFF212326),
    matLine: Color(0xFF4A4E54),
    onMat: Color(0xFFF4F5F2),
    onMatMuted: Color(0xFFB9BDB4),
    link: Color(0xFFC6F24E),
    pass: Color(0xFF5FCB8B),
    fail: Color(0xFFFF8A8F),
  );

  /// The lime accent. The same in both themes because it always carries dark
  /// text or sits on the graphite header; on pale ground use [link] instead.
  static const accent = Color(0xFFC6F24E);
  static const onAccent = Color(0xFF17181A);

  /// A failed test on the header, which is dark in both themes.
  static const faultPixel = Color(0xFFFF5C61);

  final Color ground;
  final Color surface;
  final Color ink;
  final Color inkMuted;
  final Color line;

  /// A status pixel with no result yet.
  final Color unlit;
  final Color mat;
  final Color matLine;
  final Color onMat;
  final Color onMatMuted;
  final Color link;
  final Color pass;
  final Color fail;

  @override
  TekkoColors copyWith() => this;

  @override
  TekkoColors lerp(TekkoColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension TekkoThemeContext on BuildContext {
  TekkoColors get colors => Theme.of(this).extension<TekkoColors>()!;
  TextTheme get type => Theme.of(this).textTheme;
}

abstract final class TekkoTheme {
  static const _body = 'Archivo';
  static const _display = 'ArchivoExpanded';
  static const _radius = BorderRadius.all(Radius.circular(10));
  static const _buttonSize = Size(64, 52);

  static ThemeData light() => _build(TekkoColors.light, Brightness.light);
  static ThemeData dark() => _build(TekkoColors.dark, Brightness.dark);

  static ThemeData _build(TekkoColors colors, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.mat,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
        ).copyWith(
          primary: TekkoColors.accent,
          onPrimary: TekkoColors.onAccent,
          secondary: colors.link,
          surface: colors.ground,
          onSurface: colors.ink,
          onSurfaceVariant: colors.inkMuted,
          outline: colors.line,
          outlineVariant: colors.line,
          error: colors.fail,
        );
    final text = _textTheme(colors);
    const shape = RoundedRectangleBorder(borderRadius: _radius);
    return ThemeData(
      colorScheme: scheme,
      fontFamily: _body,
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
        titleTextStyle: text.titleMedium,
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
          foregroundColor: colors.ink,
          side: BorderSide(color: colors.inkMuted),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.link,
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: _radius,
          borderSide: BorderSide(color: colors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: _radius,
          borderSide: BorderSide(color: colors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: _radius,
          borderSide: BorderSide(color: colors.link, width: 2),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.link,
        linearTrackColor: colors.line,
      ),
    );
  }

  static TextTheme _textTheme(TekkoColors colors) {
    TextStyle display(double size, FontWeight weight, double height) =>
        TextStyle(
          fontFamily: _display,
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: size * -0.012,
          color: colors.ink,
        );
    TextStyle body(double size, FontWeight weight, [Color? color]) => TextStyle(
      fontFamily: _body,
      fontSize: size,
      fontWeight: weight,
      height: 1.4,
      color: color ?? colors.ink,
    );
    return TextTheme(
      // Large readings: fixed-width digits stop live numbers from jumping.
      displayLarge: display(
        64,
        FontWeight.w700,
        1,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      headlineMedium: display(28, FontWeight.w700, 1.12),
      titleLarge: display(20, FontWeight.w600, 1.2),
      titleMedium: body(17, FontWeight.w600),
      bodyLarge: body(16, FontWeight.w400),
      bodyMedium: body(15, FontWeight.w400, colors.inkMuted),
      labelLarge: body(16, FontWeight.w600),
      labelMedium: body(
        14,
        FontWeight.w500,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}
