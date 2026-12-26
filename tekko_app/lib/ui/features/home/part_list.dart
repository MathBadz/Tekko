// The parts of one face as rows, for text too large to fit the drawing.

import 'package:flutter/material.dart';

import '../../../domain/models/device_check.dart';
import '../../../domain/models/hardware_test.dart';
import '../../core/part_map/part_layout.dart';
import '../../core/part_map/part_look.dart';
import '../../core/tekko_theme.dart';

class PartList extends StatelessWidget {
  const PartList({
    super.key,
    required this.face,
    required this.check,
    required this.onOpen,
  });

  final PhoneFace face;
  final DeviceCheck check;
  final void Function(HardwareTest test) onOpen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.xs),
    child: Column(
      children: [for (final spot in face.spots) _row(context, spot)],
    ),
  );

  Widget _row(BuildContext context, PartSpot spot) {
    final look = PartLook.of(check, spot.test);
    return InkWell(
      onTap: () => onOpen(spot.test),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(spot.name, style: context.type.titleMedium)),
            const SizedBox(width: Space.s),
            Flexible(
              child: Text(
                look.word,
                textAlign: TextAlign.end,
                style: context.figures.copyWith(
                  color: look.color(context.colors),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
