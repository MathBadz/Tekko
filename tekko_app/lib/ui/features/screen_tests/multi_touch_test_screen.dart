// Shows every finger on the glass at the same time.

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';

class MultiTouchTestScreen extends StatefulWidget {
  const MultiTouchTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<MultiTouchTestScreen> createState() => _MultiTouchTestScreenState();
}

class _MultiTouchTestScreenState extends State<MultiTouchTestScreen> {
  static const _padHeight = 340.0;

  final _points = <int, Offset>{};
  int _most = 0;

  void _update(PointerEvent event) => setState(() {
    _points[event.pointer] = event.localPosition;
    if (_points.length > _most) _most = _points.length;
  });

  void _remove(PointerEvent event) =>
      setState(() => _points.remove(event.pointer));

  @override
  Widget build(BuildContext context) => TestScaffold(
    test: HardwareTest.multiTouch,
    guided: widget.guided,
    canJudge: _most > 1,
    measurements: () => {'Most fingers at once': '$_most'},
    instructions:
        'Put several fingers on the blue area and move them. Each one '
        'should keep its own marker without jumping or vanishing.',
    children: [
      // Claims the gesture so the page does not scroll underneath.
      GestureDetector(
        onVerticalDragUpdate: (_) {},
        child: Listener(
          onPointerDown: _update,
          onPointerMove: _update,
          onPointerUp: _remove,
          onPointerCancel: _remove,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: _padHeight,
              child: CustomPaint(
                painter: _PointsPainter(Map.of(_points), context.colors),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: Space.m),
      ReadingPanel(
        children: [
          ReadingRow(label: 'Fingers now', value: '${_points.length}'),
          ReadingRow(label: 'Most at once', value: '$_most'),
        ],
      ),
    ],
  );
}

class _PointsPainter extends CustomPainter {
  const _PointsPainter(this.points, this.colors);

  static const _markerSize = 72.0;

  final Map<int, Offset> points;
  final TekkoColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.mat);
    final guide = Paint()..color = colors.matLine;
    final marker = Paint()..color = TekkoColors.accent;
    for (final point in points.values) {
      canvas
        ..drawLine(Offset(point.dx, 0), Offset(point.dx, size.height), guide)
        ..drawLine(Offset(0, point.dy), Offset(size.width, point.dy), guide)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: point, radius: _markerSize / 2),
            const Radius.circular(12),
          ),
          marker,
        );
    }
  }

  @override
  bool shouldRepaint(_PointsPainter oldDelegate) => true;
}
