// Draws one face of the phone with each part coloured by its state.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../tekko_theme.dart';
import 'part_layout.dart';
import 'part_look.dart';

class PhonePainter extends CustomPainter {
  PhonePainter({
    required this.face,
    required this.colors,
    required this.lookOf,
    this.focus,
    this.wholePhone = false,
  });

  static const _outlineWidth = 1.75;
  static const _partWidth = 1.5;

  /// The part that is next stands out by weight as well as colour.
  static const _nextWidth = 2.5;
  static const _nextTint = 0.16;
  static const _dash = 4.0;
  static const _dashGap = 3.0;
  static const _ringGap = 7.0;

  /// Space left around a part, or around the whole phone, and the zoom a still
  /// drawing stays within.
  static const _focusMargin = 90.0;
  static const _focusSideMargin = 24.0;
  static const _phoneMargin = 8.0;
  static const _minZoom = 0.3;
  static const _maxZoom = 2.4;

  final PhoneFace face;
  final TekkoColors colors;
  final PartLook Function(HardwareTest test) lookOf;

  /// The part a still drawing points at.
  final HardwareTest? focus;

  /// Fits the whole phone in, without the names of the map.
  final bool wholePhone;

  /// The tappable map, with leaders to the names.
  bool get _isMap => focus == null && !wholePhone;

  @override
  void paint(Canvas canvas, Size size) {
    if (!_isMap) _frame(canvas, size);
    _paintFace(canvas);
    for (final spot in face.spots) {
      if (spot.side == LabelSide.onPart && focus != null) continue;
      _paintPart(canvas, spot);
      if (_isMap && spot.side != LabelSide.onPart) _paintLeader(canvas, spot);
    }
    if (focus case final test?) _ring(canvas, test);
  }

  /// Scales the canvas so the phone, or the focused part, fills it.
  void _frame(Canvas canvas, Size size) {
    var bounds = PartSpot.body;
    var margin = _phoneMargin;
    var sideMargin = _phoneMargin;
    if (focus case final test?) {
      final spot = PartSpot.of(test);
      final part = spot.side == LabelSide.onPart
          ? PartSpot.screen
          : spot.bounds;
      // Always the whole width, so the phone is never cut off at one side.
      bounds = Rect.fromCenter(
        center: Offset(PartSpot.body.center.dx, part.center.dy),
        width: PartSpot.body.width,
        height: part.height,
      );
      margin = _focusMargin;
      sideMargin = _focusSideMargin;
    }
    final zoom = math
        .min(
          size.width / (bounds.width + sideMargin),
          size.height / (bounds.height + margin),
        )
        .clamp(_minZoom, _maxZoom);
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height / 2)
      ..scale(zoom)
      ..translate(-bounds.center.dx, -bounds.center.dy);
  }

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, [double width = _partWidth]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..color = color;

  void _paintFace(Canvas canvas) {
    final body = RRect.fromRectAndRadius(
      PartSpot.body,
      const Radius.circular(26),
    );
    canvas
      ..drawRRect(body, _fill(colors.surface))
      ..drawRRect(body, _stroke(colors.ink, _outlineWidth));
    switch (face) {
      case PhoneFace.front:
        _paintScreen(canvas);
      case PhoneFace.back:
        _panel(canvas, const Rect.fromLTWH(111, 46, 58, 88), 18);
      case PhoneFace.inside:
        _panel(canvas, const Rect.fromLTWH(110, 54, 130, 124), 10);
        canvas.drawRect(
          const Rect.fromLTWH(160, 183, 30, 5),
          _fill(colors.ink),
        );
    }
  }

  void _paintScreen(Canvas canvas) {
    final tested =
        focus != null && PartSpot.of(focus!).side == LabelSide.onPart;
    final look = tested ? lookOf(focus!) : PartLook.plain;
    final screen = RRect.fromRectAndRadius(
      PartSpot.screen,
      const Radius.circular(8),
    );
    canvas
      ..drawRRect(
        screen,
        _fill(switch (look) {
          PartLook.failed => colors.faultTint,
          PartLook.highlighted => look.color(colors).withValues(alpha: 0.2),
          _ => colors.partFill,
        }),
      )
      ..drawRRect(
        screen,
        _stroke(look.color(colors), look == PartLook.plain ? 1 : 3),
      );
  }

  void _panel(Canvas canvas, Rect bounds, double radius) {
    final panel = RRect.fromRectAndRadius(bounds, Radius.circular(radius));
    canvas
      ..drawRRect(panel, _fill(colors.partFill))
      ..drawRRect(panel, _stroke(colors.outline, 1));
  }

  void _paintPart(Canvas canvas, PartSpot spot) {
    final look = lookOf(spot.test);
    final bounds = spot.bounds;
    switch (spot.test) {
      case HardwareTest.proximity ||
          HardwareTest.frontCamera ||
          HardwareTest.microphone:
        canvas.drawOval(bounds, _fill(_solid(look)));
      case HardwareTest.speakers:
        for (var i = 0; i < 4; i++) {
          canvas.drawCircle(
            Offset(bounds.left + 2 + i * 6, bounds.center.dy),
            2,
            _fill(_solid(look)),
          );
        }
      case HardwareTest.buttons:
        for (final button in [
          Rect.fromLTWH(bounds.left, bounds.top, bounds.width, 46),
          Rect.fromLTWH(bounds.left, bounds.bottom - 28, bounds.width, 28),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(button, const Radius.circular(2)),
            _fill(_solid(look)),
          );
        }
      case HardwareTest.rearCamera:
        for (final y in [bounds.top + 13, bounds.bottom - 13]) {
          final centre = Offset(bounds.center.dx, y);
          canvas
            ..drawCircle(centre, 13, _fill(_solid(look)))
            ..drawCircle(centre, 5, _fill(colors.matAccent));
        }
      case HardwareTest.flash:
        canvas
          ..drawCircle(bounds.center, 5, _fill(_area(look)))
          ..drawCircle(bounds.center, 5, _stroke(look.color(colors), 2));
      case HardwareTest.nfc:
        for (final radius in [14.0, 28.0]) {
          _outline(
            canvas,
            Path()
              ..addOval(Rect.fromCircle(center: bounds.center, radius: radius)),
            look,
          );
        }
      case HardwareTest.biometrics:
        _paintFingerprint(canvas, bounds.center, look);
      default:
        final radius = switch (spot.test) {
          HardwareTest.earpiece || HardwareTest.vibration => bounds.height / 2,
          HardwareTest.chargingPort => 3.5,
          _ => 6.0,
        };
        final shape = RRect.fromRectAndRadius(bounds, Radius.circular(radius));
        canvas.drawRRect(shape, _fill(_area(look)));
        _outline(canvas, Path()..addRRect(shape), look);
    }
  }

  void _paintFingerprint(Canvas canvas, Offset centre, PartLook look) {
    final paint = _stroke(look.color(colors), 1.75);
    canvas.drawCircle(centre, 19, _fill(_area(look)));
    canvas.drawCircle(centre, 19, paint);
    for (final radius in [12.0, 6.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: radius),
        math.pi * 0.85,
        math.pi * 1.3,
        false,
        paint,
      );
    }
  }

  /// Small parts are filled, so they stay visible at their size.
  Color _solid(PartLook look) => switch (look) {
    PartLook.passed || PartLook.plain => colors.ink,
    PartLook.extra || PartLook.skipped || PartLook.toDo => colors.leader,
    PartLook.failed ||
    PartLook.next ||
    PartLook.highlighted => look.color(colors),
  };

  Color _area(PartLook look) => switch (look) {
    PartLook.failed => colors.faultTint,
    PartLook.highlighted => colors.accent,
    PartLook.next => colors.accent.withValues(alpha: _nextTint),
    _ => colors.surface,
  };

  /// Dashed while there is no verdict.
  void _outline(Canvas canvas, Path path, PartLook look) {
    // Parts this check does not ask for stay quiet.
    final paint = _stroke(switch (look) {
      PartLook.extra => colors.outline,
      PartLook.toDo => colors.leader,
      _ => look.color(colors),
    }, look == PartLook.next ? _nextWidth : _partWidth);
    if (look != PartLook.toDo && look != PartLook.skipped) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash + _dashGap) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  void _paintLeader(Canvas canvas, PartSpot spot) {
    final look = lookOf(spot.test);
    final paint = _stroke(
      look == PartLook.failed || look == PartLook.next
          ? look.color(colors)
          : colors.leader,
      1,
    );
    final part = spot.bounds;
    final label = spot.labelBounds;
    // A tall part takes the line level with its name.
    final y = spot.labelY > part.top && spot.labelY < part.bottom
        ? spot.labelY
        : part.center.dy;
    final path = Path();
    switch (spot.side) {
      case LabelSide.left:
        path
          ..moveTo(part.left, y)
          ..lineTo(math.min(part.left - 2, 112), y)
          ..lineTo(label.right + 2, spot.labelY);
      case LabelSide.right:
        path
          ..moveTo(part.right, y)
          ..lineTo(math.max(part.right + 2, 238), y)
          ..lineTo(label.left - 2, spot.labelY);
      case LabelSide.below:
        path
          ..moveTo(part.center.dx, part.bottom)
          ..lineTo(part.center.dx, label.top + 4);
      case LabelSide.onPart:
        return;
    }
    canvas.drawPath(path, paint);
  }

  void _ring(Canvas canvas, HardwareTest test) {
    final spot = PartSpot.of(test);
    if (spot.side == LabelSide.onPart || spot.bounds.longestSide > 60) return;
    final look = lookOf(test);
    if (look == PartLook.plain) return;
    // Follows the part's shape, so it stays clear of its neighbours.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        spot.bounds.inflate(_ringGap),
        Radius.circular(spot.bounds.shortestSide / 2 + _ringGap),
      ),
      _stroke(look.color(colors), 2),
    );
  }

  @override
  bool shouldRepaint(PhonePainter oldDelegate) => true;
}
