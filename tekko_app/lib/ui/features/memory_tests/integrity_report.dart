// The progress bar and verdict shared by the RAM and storage tests.

import 'package:flutter/material.dart';

import '../../../domain/format.dart';
import '../../../domain/models/integrity.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import 'integrity_view_model.dart';

/// What goes into the report for a finished test.
Map<String, String> integrityMeasurements(IntegrityResult? result) => {
  if (result != null) ...{
    'Tested': formatBytes(result.testedBytes),
    'Wrong values': '${result.wrongWords} (pass needs 0)',
    if (result.unreadableBlocks > 0)
      'Unreadable blocks': '${result.unreadableBlocks} (pass needs 0)',
  },
};

class IntegrityOutcome extends StatelessWidget {
  const IntegrityOutcome({
    super.key,
    required this.model,
    required this.limits,
  });

  final IntegrityViewModel model;

  /// What a pass does not prove, in words for the user.
  final String limits;

  @override
  Widget build(BuildContext context) {
    if (model.isRunning) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${(model.progress * 100).floor()}%',
            style: context.type.displayLarge,
          ),
          const SizedBox(height: Space.s),
          LinearProgressIndicator(value: model.progress, minHeight: 8),
          const SizedBox(height: Space.s),
          Text(model.step, style: context.type.bodyMedium),
          const SizedBox(height: Space.m),
          OutlinedButton.icon(
            onPressed: model.cancel,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Stop'),
          ),
        ],
      );
    }
    final result = model.result;
    if (result == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          result.passed
              ? 'No faults found'
              : 'Data did not come back as written',
          style: context.type.titleLarge,
        ),
        const SizedBox(height: Space.s),
        Text(
          result.passed
              ? limits
              : 'Restart the phone and run it again. If it fails twice, '
                    'suspect a hardware fault.',
          style: context.type.bodyMedium,
        ),
        const SizedBox(height: Space.m),
        ReadingPanel(
          children: [
            ReadingRow(label: 'Tested', value: formatBytes(result.testedBytes)),
            ReadingRow(
              label: 'Wrong values (pass needs 0)',
              value: '${result.wrongWords}',
              valueColor: result.wrongWords == 0
                  ? context.colors.pass
                  : context.colors.fail,
            ),
            if (result.unreadableBlocks > 0)
              ReadingRow(
                label: 'Unreadable blocks (pass needs 0)',
                value: '${result.unreadableBlocks}',
                valueColor: context.colors.fail,
              ),
            ReadingRow(
              label: 'Time taken',
              value: '${(result.took.inMilliseconds / 1000).ceil()} s',
            ),
          ],
        ),
      ],
    );
  }
}
