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
    ground: Color(0xFFF1F5F8),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF0E1C28),
    inkMuted: Color(0xFF4D5E6D),
    line: Color(0xFFD3DDE5),
    unlit: Color(0xFFA9B9C6),
    mat: Color(0xFF134B80),
    matLine: Color(0xFF3A6E9F),
    onMat: Color(0xFFFFFFFF),
    onMatMuted: Color(0xFFC3D8EA),
    link: Color(0xFF134B80),
    pass: Color(0xFF16734A),
    fail: Color(0xFFB92D26),
  );

  static const dark = TekkoColors(
    ground: Color(0xFF0B151E),
    surface: Color(0xFF13212D),
    ink: Color(0xFFE9F0F5),
    inkMuted: Color(0xFF9DAFBE),
    line: Color(0xFF273A4A),
    unlit: Color(0xFF4C6376),
    mat: Color(0xFF123F6B),
    matLine: Color(0xFF38658F),
    onMat: Color(0xFFFFFFFF),
    onMatMuted: Color(0xFFBCD3E6),
    link: Color(0xFF8CC1F0),
    pass: Color(0xFF63CB95),
    fail: Color(0xFFFF9087),
  );

  /// Kapton tape. The same in both themes because it always carries dark text.
  static const kapton = Color(0xFFF2A521);
  static const onKapton = Color(0xFF1B1300);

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
        ).copyWith(
          primary: TekkoColors.kapton,
          onPrimary: TekkoColors.onKapton,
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
        color: TekkoColors.kapton,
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
