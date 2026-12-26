// One face of the phone with its parts named. Tapping a part opens its test.

import 'package:flutter/material.dart';

import '../../../domain/models/device_check.dart';
import '../../../domain/models/hardware_test.dart';
import '../tekko_theme.dart';
import 'part_layout.dart';
import 'part_look.dart';
import 'phone_painter.dart';

class PartMap extends StatelessWidget {
  const PartMap({
    super.key,
    required this.face,
    required this.check,
    required this.onOpen,
  });

  /// The drawing has fixed positions, so its names grow only a little. Larger
  /// text settings get a list instead.
  static const maxTextScale = 1.15;

  /// Wider than this, as on a tablet, the drawing stops growing.
  static const _maxWidth = 430.0;

  /// Empty height above the highest name, left out so the card stays short.
  static const _topTrim = 20.0;

  final PhoneFace face;
  final DeviceCheck check;
  final void Function(HardwareTest test) onOpen;

  /// Parts are tappable as well as their names.
  void _tapDrawing(Offset at) {
    for (final spot in face.spots) {
      if (spot.bounds.inflate(8).contains(at)) {
        onOpen(spot.test);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: FittedBox(
        child: SizedBox(
          width: PartSpot.drawing.width,
          height: PartSpot.drawing.height - _topTrim,
          child: Stack(
            children: [
              Positioned(left: 0, top: -_topTrim, child: _drawing(context)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _drawing(BuildContext context) => SizedBox.fromSize(
    size: PartSpot.drawing,
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: (details) => _tapDrawing(details.localPosition),
        child: Stack(
          children: [
            CustomPaint(
              size: PartSpot.drawing,
              painter: PhonePainter(
                face: face,
                colors: context.colors,
                lookOf: (test) => PartLook.of(check, test),
              ),
            ),
            for (final spot in face.spots)
              Positioned.fromRect(
                rect: spot.labelBounds,
                child: _PartName(
                  spot: spot,
                  look: PartLook.of(check, spot.test),
                  onTap: () => onOpen(spot.test),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _PartName extends StatelessWidget {
  const _PartName({
    required this.spot,
    required this.look,
    required this.onTap,
  });

  final PartSpot spot;
  final PartLook look;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final align = switch (spot.side) {
      LabelSide.left => CrossAxisAlignment.end,
      LabelSide.right => CrossAxisAlignment.start,
      LabelSide.below || LabelSide.onPart => CrossAxisAlignment.center,
    };
    final isMarked = look == PartLook.failed || look == PartLook.toDo;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: switch (spot.side) {
              LabelSide.left => Alignment.centerRight,
              LabelSide.right => Alignment.centerLeft,
              LabelSide.below || LabelSide.onPart => Alignment.center,
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: align,
              children: [
                Text(
                  spot.name,
                  style: context.type.titleSmall?.copyWith(
                    color: isMarked ? look.color(colors) : colors.ink,
                    height: 1.2,
                  ),
                ),
                Text(
                  look.word,
                  style: context.figures.copyWith(
                    fontSize: 11,
                    color: look.color(colors),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
