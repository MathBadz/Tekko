// Picks which side of the phone is drawn, with what is left to test on each.

import 'package:flutter/material.dart';

import '../../../domain/models/device_check.dart';
import '../../../domain/models/test_result.dart';
import '../../core/part_map/part_layout.dart';
import '../../core/tekko_theme.dart';

class FaceTabs extends StatelessWidget {
  const FaceTabs({
    super.key,
    required this.face,
    required this.check,
    required this.onFace,
  });

  /// Tall enough to tap, with the chosen tab drawn a little inside it.
  static const _tapHeight = 48.0;
  static const _inset = Space.xs;
  static const _radius = BorderRadius.all(Radius.circular(12));
  static const _tabRadius = BorderRadius.all(Radius.circular(8));
  static const _faultIconSize = 14.0;

  final PhoneFace face;
  final DeviceCheck check;
  final void Function(PhoneFace face) onFace;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.line,
    borderRadius: _radius,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: _inset / 2),
      child: Row(
        children: [
          for (final each in PhoneFace.values)
            Expanded(child: _tab(context, each)),
        ],
      ),
    ),
  );

  Widget _tab(BuildContext context, PhoneFace each) {
    final colors = context.colors;
    final isChosen = each == face;
    final left = each.spots
        .where(
          (spot) =>
              check.planned.contains(spot.test) &&
              !check.results.containsKey(spot.test),
        )
        .length;
    final isFaulty = each.spots.any(
      (spot) => check.results[spot.test]?.outcome == TestOutcome.failed,
    );
    return Semantics(
      button: true,
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: () => onFace(each),
        borderRadius: _tabRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _inset / 2,
            vertical: _inset,
          ),
          child: Ink(
            height: _tapHeight - _inset * 2,
            decoration: BoxDecoration(
              color: isChosen ? colors.surface : null,
              borderRadius: _tabRadius,
            ),
            // Large text shrinks to fit instead of running over the edge.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  if (isFaulty) ...[
                    Icon(
                      Icons.error_rounded,
                      size: _faultIconSize,
                      color: colors.fail,
                      semanticLabel: 'has a fault',
                    ),
                    const SizedBox(width: Space.xs),
                  ],
                  Text(each.label, style: context.type.labelMedium),
                  const SizedBox(width: Space.xs),
                  Text(
                    left == 0 ? 'done' : '$left left',
                    style: context.type.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
