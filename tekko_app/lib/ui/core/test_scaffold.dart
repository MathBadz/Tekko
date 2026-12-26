// Frame shared by every hardware test: title, instructions, and the verdict.

import 'package:flutter/material.dart';

import '../../domain/models/hardware_test.dart';
import '../../domain/models/test_result.dart';
import 'app_scope.dart';
import 'hardware_view_model.dart';
import 'test_icons.dart';
import 'tekko_theme.dart';
import 'widgets.dart';

/// Position within a guided full check.
class GuidedStep {
  const GuidedStep(this.number, this.total);

  final int number;
  final int total;
}

class TestScaffold extends StatelessWidget {
  const TestScaffold({
    super.key,
    required this.test,
    required this.instructions,
    required this.children,
    this.guided,
    this.viewModel,
    this.measurements,
    this.canJudge = true,
  });

  final HardwareTest test;
  final String instructions;
  final List<Widget> children;
  final GuidedStep? guided;

  /// Shows its problems above the test when given.
  final HardwareViewModel? viewModel;

  /// Read at the moment of the verdict so the report gets the latest values.
  final Map<String, String> Function()? measurements;

  /// False until there is something to judge.
  final bool canJudge;

  void _finish(BuildContext context, TestOutcome outcome) {
    AppScope.of(
      context,
    ).checks.record(test, outcome, measurements?.call() ?? const {});
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final step = guided;
    final model = viewModel;
    return Scaffold(
      appBar: AppBar(
        title: step == null
            ? null
            : Text(
                'Test ${step.number} of ${step.total}',
                style: context.type.bodyMedium,
              ),
        actions: [
          if (step != null)
            Padding(
              padding: const EdgeInsets.only(right: Space.s),
              child: TextButton(
                onPressed: () => _finish(context, TestOutcome.skipped),
                child: const Text('Skip'),
              ),
            ),
        ],
      ),
      body: PageBody(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconTile(test.icon, size: 60),
          ),
          const SizedBox(height: Space.m),
          Semantics(
            header: true,
            child: Text(test.label, style: context.type.headlineMedium),
          ),
          const SizedBox(height: Space.s),
          Text(instructions, style: context.type.bodyLarge),
          const SizedBox(height: Space.l),
          if (model?.problem case final problem?) ...[
            Notice(
              message: problem,
              actionLabel: model!.needsSettings ? 'Open Settings' : null,
              onAction: model.openSettings,
            ),
            const SizedBox(height: Space.m),
          ],
          ...children,
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, Space.s, 20, Space.m),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Space.maxContentWidth - 40,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _finish(context, TestOutcome.failed),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Fail'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: canJudge
                        ? () => _finish(context, TestOutcome.passed)
                        : null,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Pass'),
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
