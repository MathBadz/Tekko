// A still drawing that points at one part.

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../tekko_theme.dart';
import 'part_layout.dart';
import 'part_look.dart';
import 'phone_painter.dart';

class PartCloseUp extends StatelessWidget {
  const PartCloseUp(this.test, {super.key, this.look = PartLook.highlighted});

  final HardwareTest test;
  final PartLook look;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.infinite,
      painter: PhonePainter(
        face: PartSpot.of(test).face,
        colors: context.colors,
        lookOf: (other) => other == test ? look : PartLook.plain,
        focus: test,
      ),
    ),
  );
}
