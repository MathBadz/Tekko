// The result of a phone check: read it, label it, share it.

import 'package:flutter/material.dart';

import '../../../data/services/platform_service.dart';
import '../../../domain/models/device_check.dart';
import '../../../domain/report_text.dart';
import '../../core/app_scope.dart';
import '../../core/tekko_mascot.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import '../benchmark/benchmark_screen.dart';
import 'result_sections.dart';

class ReportScreen extends StatefulWidget {
  /// Shows the check in progress, or [past] when opened from the history.
  const ReportScreen({super.key, this.past});

  final DeviceCheck? past;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _mascotHeight = 120.0;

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
    final scope = AppScope.of(context);
    try {
      await scope.platform.shareText(
        buildReportText(check, shopName: scope.settings.settings.shopName),
      );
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
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      check.headline,
                      style: context.type.headlineMedium,
                    ),
                  ),
                ),
                const SizedBox(width: Space.m),
                TekkoMascot(mood: MascotMood.of(check), height: _mascotHeight),
              ],
            ),
            const SizedBox(height: Space.s),
            Text(
              '${check.deviceName} · ${check.osLabel}\n'
              '${formatDateTime(check.startedAt)}',
              style: context.figures.copyWith(
                fontSize: 12,
                color: context.colors.inkMuted,
              ),
            ),
            if (check.mode case final mode?)
              Text(mode.label, style: context.type.bodyMedium),
            const SizedBox(height: Space.m),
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
            ...resultSections(context, check),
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
          ],
        ),
        bottomNavigationBar: BottomActions(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: check.isEmpty ? null : () => _share(check),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Share report'),
              ),
              if (widget.past == null && !check.isEmpty)
                TextButton(
                  onPressed: _startNew,
                  child: const Text('Save and start a new check'),
                ),
            ],
          ),
        ),
      );
    },
  );
}
