// Where the check stands, shown on one face of the phone at a time.

import 'package:flutter/material.dart';

import '../../../domain/models/device_check.dart';
import '../../../domain/models/test_result.dart';
import '../../core/part_map/part_layout.dart';
import '../../core/part_map/part_map.dart';
import '../../core/tekko_theme.dart';
import 'part_list.dart';
import 'test_navigator.dart';

class CheckOverview extends StatelessWidget {
  const CheckOverview({
    super.key,
    required this.check,
    required this.face,
    required this.onFace,
    required this.onChangeMode,
  });

  final DeviceCheck check;
  final PhoneFace face;
  final void Function(PhoneFace face) onFace;
  final VoidCallback onChangeMode;

  bool _hasFault(PhoneFace face) => face.spots.any(
    (spot) => check.results[spot.test]?.outcome == TestOutcome.failed,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failed = check.count(TestOutcome.failed);
    final faults = switch (failed) {
      0 => 'No faults',
      1 => '1 fault',
      _ => '$failed faults',
    };
    final needsList =
        MediaQuery.textScalerOf(context).scale(1) > PartMap.maxTextScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // One row, so the whole drawing fits above the main button.
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: faults,
                          style: context.type.labelLarge?.copyWith(
                            color: failed > 0 ? colors.fail : colors.ink,
                          ),
                        ),
                        TextSpan(
                          text:
                              '  ·  ${check.done} of '
                              '${check.planned.length} tested',
                          style: context.type.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  Text(check.mode?.label ?? '', style: context.type.bodyMedium),
                ],
              ),
            ),
            TextButton(onPressed: onChangeMode, child: const Text('Change')),
          ],
        ),
        SegmentedButton<PhoneFace>(
          showSelectedIcon: false,
          segments: [
            for (final each in PhoneFace.values)
              ButtonSegment(
                value: each,
                label: Text('${each.label} ${each.spots.length}'),
                icon: _hasFault(each)
                    ? Icon(
                        Icons.error_rounded,
                        size: 16,
                        color: colors.fail,
                        semanticLabel: 'has a fault',
                      )
                    : null,
              ),
          ],
          selected: {face},
          onSelectionChanged: (selection) => onFace(selection.first),
        ),
        const SizedBox(height: Space.s),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: Space.cardRadius,
          ),
          child: needsList
              ? PartList(
                  face: face,
                  check: check,
                  onOpen: (test) => openTest(context, test),
                )
              : PartMap(
                  face: face,
                  check: check,
                  onOpen: (test) => openTest(context, test),
                ),
        ),
      ],
    );
  }
}
