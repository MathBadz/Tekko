// Where the check stands, shown on one face of the phone at a time.

import 'package:flutter/material.dart';

import '../../../domain/models/device_check.dart';
import '../../../domain/models/test_result.dart';
import '../../core/part_map/part_layout.dart';
import '../../core/part_map/part_map.dart';
import '../../core/tekko_theme.dart';
import 'face_tabs.dart';
import 'part_list.dart';
import 'test_navigator.dart';
import 'verdict_bar.dart';

class CheckOverview extends StatelessWidget {
  const CheckOverview({
    super.key,
    required this.check,
    required this.face,
    required this.onFace,
    required this.onChangeMode,
  });

  static const _modeIconSize = 18.0;

  final DeviceCheck check;
  final PhoneFace face;
  final void Function(PhoneFace face) onFace;
  final VoidCallback onChangeMode;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failed = check.count(TestOutcome.failed);
    final needsList =
        MediaQuery.textScalerOf(context).scale(1) > PartMap.maxTextScale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // One row of words, so the whole drawing fits above the main button.
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: failed == 0
                          ? 'No faults'
                          : DeviceCheck.faultCount(failed),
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
            ),
            // Names the mode, and opens the choice again.
            TextButton.icon(
              onPressed: onChangeMode,
              iconAlignment: IconAlignment.end,
              style: TextButton.styleFrom(
                foregroundColor: colors.ink,
                padding: const EdgeInsets.only(left: Space.s),
              ),
              icon: const Icon(Icons.expand_more_rounded, size: _modeIconSize),
              label: Text(check.mode?.label ?? ''),
            ),
          ],
        ),
        VerdictBar(
          passed: check.count(TestOutcome.passed),
          failed: failed,
          total: check.planned.length,
        ),
        const SizedBox(height: Space.s),
        FaceTabs(face: face, check: check, onFace: onFace),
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
