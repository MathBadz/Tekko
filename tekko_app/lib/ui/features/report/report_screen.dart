// The result of a phone check: read it, label it, share it.

import 'package:flutter/material.dart';

import '../../../data/services/platform_service.dart';
import '../../../domain/models/device_check.dart';
import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/test_result.dart';
import '../../../domain/report_text.dart';
import '../../core/app_scope.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import '../benchmark/benchmark_screen.dart';

class ReportScreen extends StatefulWidget {
  /// Shows the check in progress, or [past] when opened from the history.
  const ReportScreen({super.key, this.past});

  final DeviceCheck? past;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late final _checks = AppScope.of(context).checks;
  late final _reference = TextEditingController(
    text: _checks.current.jobReference,
  );

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _share(DeviceCheck check) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).platform.shareText(buildReportText(check));
    } on HardwareUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _startNew() {
    _checks.startNewCheck();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _checks,
    builder: (context, _) {
      final check = widget.past ?? _checks.current;
      final benchmark = check.benchmark;
      final stability = check.sustained?.stabilityPercent;
      return Scaffold(
        appBar: AppBar(),
        body: PageBody(
          children: [
            Semantics(
              header: true,
              child: Text(check.headline, style: context.type.headlineMedium),
            ),
            const SizedBox(height: Space.s),
            Text(
              '${check.deviceName}, ${check.osLabel}\n'
              '${formatDateTime(check.startedAt)}',
              style: context.type.bodyMedium,
            ),
            const SizedBox(height: Space.l),
            if (widget.past == null)
              TextField(
                controller: _reference,
                onChanged: _checks.setJobReference,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Job number or customer name',
                ),
              )
            else if (check.jobReference.isNotEmpty)
              ReadingPanel(
                children: [ReadingRow(label: 'Job', value: check.jobReference)],
              ),
            for (final group in TestGroup.values) ...[
              SectionTitle(group.label),
              ReadingPanel(
                children: [
                  for (final test in HardwareTest.inGroup(group))
                    _ResultRow(test: test, result: check.results[test]),
                ],
              ),
            ],
            if (benchmark != null) ...[
              SectionTitle('Benchmark ${benchmark.overallScore ?? ''}'),
              BenchmarkBreakdown(report: benchmark),
            ],
            if (stability != null) ...[
              const SectionTitle('Heat test'),
              ReadingPanel(
                children: [
                  ReadingRow(
                    label:
                        'Stability over ${check.sustained!.length.inMinutes} min',
                    value: '${stability.round()}%',
                  ),
                ],
              ),
            ],
            const SizedBox(height: Space.l),
            FilledButton(
              onPressed: check.isEmpty ? null : () => _share(check),
              child: const Text('Share report'),
            ),
            if (widget.past == null && !check.isEmpty) ...[
              const SizedBox(height: Space.s),
              OutlinedButton(
                onPressed: _startNew,
                child: const Text('Save and start a new check'),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.test, required this.result});

  final HardwareTest test;
  final TestResult? result;

  @override
  Widget build(BuildContext context) {
    final measurements = result?.measurements.entries ?? const [];
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Column(
          children: [
            Row(
              children: [
                StatusPixel(outcome: result?.outcome),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(test.label, style: context.type.titleMedium),
                ),
                Text(
                  result?.outcome.label ?? 'Not run',
                  style: context.type.labelMedium,
                ),
              ],
            ),
            for (final reading in measurements)
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(reading.key, style: context.type.bodyMedium),
                    ),
                    Text(reading.value, style: context.type.bodyMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
