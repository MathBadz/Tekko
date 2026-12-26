// A fixed, demanding 2D scene. Its content is part of the benchmark: changing it
// requires a new BenchmarkConfig.version.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../domain/benchmark/benchmark_config.dart';
import '../../core/tekko_theme.dart';

class RenderingScene extends StatefulWidget {
  const RenderingScene({super.key, required this.onFinished});

  /// Receives build plus raster time for each frame, in milliseconds.
  final ValueChanged<List<double>> onFinished;

  @override
  State<RenderingScene> createState() => _RenderingSceneState();
}

class _RenderingSceneState extends State<RenderingScene>
    with SingleTickerProviderStateMixin {
  /// Release builds deliver frame timings about once a second.
  static const _flushWait = Duration(milliseconds: 1300);

  late final Ticker _ticker = createTicker(_onTick);
  final _time = ValueNotifier<double>(0);
  final _costs = <double>[];
  bool _isRecording = false;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _ticker.start();
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!_isRecording) return;
    for (final timing in timings) {
      _costs.add(
        (timing.buildDuration + timing.rasterDuration).inMicroseconds / 1000,
      );
    }
  }

  void _onTick(Duration elapsed) {
    _time.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    _isRecording = elapsed > BenchmarkConfig.renderingWarmUp;
    final end =
        BenchmarkConfig.renderingWarmUp +
        BenchmarkConfig.renderingDuration +
        _flushWait;
    if (elapsed > end && !_isFinished) {
      _isFinished = true;
      widget.onFinished(_costs);
    }
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRect(
      child: CustomPaint(painter: _ScenePainter(_time), size: Size.infinite),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.time) : super(repaint: time);

  static const _tileCount = 420;
  static const _curveCount = 36;
  static const _curvePoints = 48;
  static const _softCount = 14;
  static const _ground = TekkoColors.onAccent;
  static const _accent = TekkoColors.accent;

  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    canvas.drawRect(Offset.zero & size, Paint()..color = _ground);
    _paintSoftShapes(canvas, size, t);
    _paintCurves(canvas, size, t);
    _paintTiles(canvas, size, t);
  }

  void _paintSoftShapes(Canvas canvas, Size size, double t) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    for (var i = 0; i < _softCount; i++) {
      final angle = t * 0.6 + i * 2.4;
      canvas.drawCircle(
        size.center(
          Offset(
            math.cos(angle) * size.width * 0.4,
            math.sin(angle * 1.3) * size.height * 0.4,
          ),
        ),
        size.shortestSide * 0.16,
        paint,
      );
    }
  }

  void _paintCurves(Canvas canvas, Size size, double t) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: 0.35);
    for (var curve = 0; curve < _curveCount; curve++) {
      final path = Path();
      for (var i = 0; i <= _curvePoints; i++) {
        final x = size.width * i / _curvePoints;
        final y =
            size.height * (curve + 0.5) / _curveCount +
            math.sin(i * 0.4 + t * 2 + curve) * 9;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  void _paintTiles(Canvas canvas, Size size, double t) {
    const tile = Rect.fromLTWH(-11, -11, 22, 22);
    final shape = RRect.fromRectAndRadius(tile, const Radius.circular(5));
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [_accent, Colors.white],
      ).createShader(tile);
    for (var i = 0; i < _tileCount; i++) {
      final phase = i * 0.618;
      canvas
        ..save()
        ..translate(
          size.width * (0.5 + 0.5 * math.sin(phase * 7 + t * 0.7)),
          size.height * (0.5 + 0.5 * math.cos(phase * 5 + t * 0.9)),
        )
        ..rotate(t + phase)
        ..drawRRect(shape, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) => time != oldDelegate.time;
}
