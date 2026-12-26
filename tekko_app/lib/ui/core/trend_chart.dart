// The recent history of one figure as a filled line, newest on the right.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tekko_theme.dart';

class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.values,
    required this.slots,
    required this.ceiling,
  });

  static const _height = 72.0;

  /// Oldest first. A null leaves a gap.
  final List<double?> values;

  /// How many readings span the full width.
  final int slots;

  /// The value drawn at the top.
  final double ceiling;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: _height,
      width: double.infinity,
      child: CustomPaint(
        painter: _TrendPainter(
          values: List.of(values),
          slots: slots,
          ceiling: ceiling,
          colors: context.colors,
        ),
      ),
    ),
  );
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.values,
    required this.slots,
    required this.ceiling,
    required this.colors,
  });

  final List<double?> values;
  final int slots;
  final double ceiling;
  final TekkoColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = colors.line;
    for (final level in const [0.0, 0.5, 1.0]) {
      final y = size.height * level;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (ceiling <= 0 || slots < 2) return;

    final step = size.width / (slots - 1);
    final line = Paint()
      ..color = colors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = colors.accent.withValues(alpha: 0.12);

    var run = <Offset>[];
    void draw() {
      if (run.length > 1) {
        final path = Path()..addPolygon(run, false);
        final area = Path()
          ..addPolygon([
            Offset(run.first.dx, size.height),
            ...run,
            Offset(run.last.dx, size.height),
          ], true);
        canvas
          ..drawPath(area, fill)
          ..drawPath(path, line);
      }
      run = [];
    }

    for (final (index, value) in values.indexed) {
      if (value == null) {
        draw();
        continue;
      }
      final share = math.min(value / ceiling, 1.0);
      run.add(
        Offset(
          size.width - step * (values.length - 1 - index),
          size.height - size.height * share,
        ),
      );
    }
    draw();
  }

  @override
  bool shouldRepaint(_TrendPainter oldDelegate) => true;
}
