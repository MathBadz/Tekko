// The app icon drawn small: a part map of nine squares on a blue tile.

import 'package:flutter/material.dart';

import 'tekko_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  static const _size = 24.0;

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox.square(
      dimension: _size,
      child: CustomPaint(painter: _MarkPainter()),
    ),
  );
}

/// The icon keeps its own colours in both themes.
class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  // The icon's geometry on a 32 unit grid, as in the website's favicon.
  static const _grid = 32.0;
  static const _tileCorner = 7.0;
  static const _square = 5.5;
  static const _squareCorner = 1.0;
  static const _start = 6.0;
  static const _middle = 13.25;
  static const _end = 20.5;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / _grid;
    void square(double x, double y, Color color) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x * unit, y * unit, _square * unit, _square * unit),
        Radius.circular(_squareCorner * unit),
      ),
      Paint()..color = color,
    );
    final white = TekkoColors.light.surface;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(_tileCorner * unit),
      ),
      Paint()..color = TekkoColors.light.accent,
    );
    for (final x in [_start, _middle, _end]) {
      square(x, _start, white);
    }
    square(_middle, _middle, TekkoColors.dark.accent);
    square(_middle, _end, white);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
