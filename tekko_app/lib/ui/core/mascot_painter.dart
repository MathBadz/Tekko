// Draws Tekko in code, at one moment of what it is doing.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'mascot_moves.dart';
import 'tekko_theme.dart';

/// Like the app icon, it keeps its own colours in both themes.
class MascotPainter extends CustomPainter {
  MascotPainter({required this.mood, required this.act, required this.progress})
    : super(repaint: progress);

  final MascotMood mood;
  final MascotAct act;
  final Animation<double> progress;

  // Drawing units, measured from the middle of the body.
  static const _width = 160.0;
  static const _height = 192.0;
  static const _top = 94.0;
  static const _feet = 93.0;
  static const aspect = _width / _height;

  static const _body = Rect.fromLTWH(-45, -80, 90, 160);
  static const _screen = Rect.fromLTWH(-37, -69, 74, 138);
  static const _speaker = Rect.fromLTWH(-10, -76, 20, 3);
  static const _lens = Offset(17, -20);
  static const _lensRadius = 17.0;

  /// Where the waving hand is at the top of a wave.
  static const _waveHand = Offset(68, -32);
  static const _waveBend = Offset(72, 6);

  static final _blue = TekkoColors.light.accent;
  static final _paleBlue = TekkoColors.dark.accent;
  static final _white = TekkoColors.light.surface;
  static final _ink = TekkoColors.light.ink;
  static final _glass = Color.lerp(_white, _paleBlue, 0.22)!;

  static Paint _fill(Color color) => Paint()..color = color;

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  static Path _curve(Offset from, Offset bend, Offset to) => Path()
    ..moveTo(from.dx, from.dy)
    ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy);

  static RRect _round(Rect rect, double radius) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  void paint(Canvas canvas, Size size) {
    final pose = MascotPose.of(act, progress.value);
    final unit = math.min(size.width / _width, size.height / _height);
    canvas
      ..save()
      ..translate(
        size.width / 2,
        (size.height - _height * unit) / 2 + _top * unit,
      )
      ..scale(unit)
      ..translate(0, _feet - pose.lift)
      ..rotate(pose.tilt)
      ..translate(0, -_feet);
    _paintLimbs(canvas, pose);
    canvas
      ..drawRRect(_round(_body, 18), _fill(_blue))
      ..drawRRect(_round(_screen, 10), _fill(_white))
      ..drawRRect(_round(_speaker, 1.5), _fill(_paleBlue));
    _paintFace(canvas, pose);
    canvas.restore();
  }

  /// Arms go up for a pass and hang for a fault. The right one can wave.
  void _paintLimbs(Canvas canvas, MascotPose pose) {
    final (bend, hand) = switch (mood) {
      MascotMood.ready => (const Offset(67, 14), const Offset(65, 40)),
      MascotMood.happy => (const Offset(69, 2), const Offset(67, -26)),
      MascotMood.worried => (const Offset(63, 22), const Offset(57, 48)),
    };
    final limb = _line(_blue, 9);
    for (final side in const [-1.0, 1.0]) {
      final isWaving = side > 0;
      final raise = isWaving ? math.max(pose.flap, pose.wave) : pose.flap;
      final elbow = Offset.lerp(bend, _waveBend, raise)!;
      final end =
          Offset.lerp(hand, _waveHand, raise)! +
          Offset(isWaving ? pose.swing : 0, 0);
      canvas
        ..drawPath(
          _curve(
            Offset(45 * side, 8),
            Offset(elbow.dx * side, elbow.dy),
            Offset(end.dx * side, end.dy),
          ),
          limb,
        )
        ..drawLine(Offset(18 * side, 80), Offset(18 * side, _feet), limb);
    }
  }

  /// A round eye that flattens as it blinks.
  void _paintEye(Canvas canvas, Offset centre, double radius, double openness) {
    canvas.drawOval(
      Rect.fromCenter(
        center: centre,
        width: radius * 2,
        height: radius * 2 * openness,
      ),
      _fill(_ink),
    );
  }

  void _paintFace(Canvas canvas, MascotPose pose) {
    final isWorried = mood == MascotMood.worried;
    final rim = isWorried ? TekkoColors.light.fail : _ink;
    final look = Offset(pose.glance, 0);
    canvas
      ..drawLine(const Offset(29, -8), const Offset(40, 7), _line(_ink, 6))
      ..drawCircle(
        _lens,
        _lensRadius,
        _fill(isWorried ? TekkoColors.light.faultTint : _glass),
      )
      ..drawCircle(_lens, _lensRadius, _line(rim, 4));

    switch (mood) {
      case MascotMood.ready:
        _paintEye(canvas, const Offset(-17, -20) + look, 6, pose.openness);
        _paintEye(canvas, _lens + look, 9, pose.openness);
        if (pose.openness > 0.6) {
          canvas.drawCircle(
            const Offset(20.5, -23.5) + look,
            2.8,
            _fill(_white),
          );
        }
        canvas.drawPath(
          _curve(
            const Offset(-13, 18),
            const Offset(0, 29),
            const Offset(13, 18),
          ),
          _line(_ink, 4.5),
        );
      case MascotMood.happy:
        final eye = _line(_ink, 5);
        canvas
          ..drawPath(
            _curve(
              const Offset(-25, -16),
              const Offset(-17, -28),
              const Offset(-9, -16),
            ),
            eye,
          )
          ..drawPath(
            _curve(
              const Offset(8, -16),
              const Offset(17, -29),
              const Offset(26, -16),
            ),
            eye,
          )
          ..drawPath(
            _curve(
              const Offset(-18, 14),
              const Offset(0, 38),
              const Offset(18, 14),
            )..close(),
            _fill(_ink),
          );
      case MascotMood.worried:
        _paintEye(canvas, const Offset(-17, -18) + look, 7, pose.openness);
        _paintEye(canvas, const Offset(17, -18) + look, 8, pose.openness);
        canvas
          // Raised at the inner end, so it reads as worry and not as anger.
          ..drawLine(
            const Offset(-28, -30),
            const Offset(-10, -36),
            _line(_ink, 5),
          )
          ..drawPath(
            _curve(
              const Offset(-14, 28),
              const Offset(0, 15),
              const Offset(14, 28),
            ),
            _line(_ink, 5),
          );
    }
  }

  @override
  bool shouldRepaint(MascotPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.act != act;
}
