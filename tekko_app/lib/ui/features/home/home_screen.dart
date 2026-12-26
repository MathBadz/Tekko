// Start page: the phone, the state of its check, and every test.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/check_repository.dart';
import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/test_result.dart';
import '../../core/app_scope.dart';
import '../../core/test_icons.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import '../benchmark/benchmark_screen.dart';
import '../details/details_screen.dart';
import '../live/live_screen.dart';
import '../report/history_screen.dart';
import '../report/report_screen.dart';
import 'test_navigator.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final checks = AppScope.of(context).checks;
    return ListenableBuilder(
      listenable: checks,
      builder: (context, _) {
        final score = checks.current.benchmark?.overallScore;
        // Keeps the clock readable: list content never scrolls beneath it.
        return AnnotatedRegion(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            body: Column(
              children: [
                ColoredBox(
                  color: context.colors.mat,
                  child: SizedBox(
                    width: double.infinity,
                    height: MediaQuery.paddingOf(context).top,
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _MatHeader(
                        checks: checks,
                        onHistory: () => _open(context, const HistoryScreen()),
                        onReport: () => _open(context, const ReportScreen()),
                      ),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: Space.maxContentWidth,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              0,
                              20,
                              Space.xl,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SectionTitle('This phone'),
                                _TestRow(
                                  icon: Icons.info_rounded,
                                  label: 'Phone details',
                                  summary: 'Chip, memory, screen, battery',
                                  onTap: () =>
                                      _open(context, const DetailsScreen()),
                                ),
                                _TestRow(
                                  icon: Icons.show_chart_rounded,
                                  label: 'Live stats',
                                  summary: 'Memory, chip, battery, network',
                                  onTap: () =>
                                      _open(context, const LiveScreen()),
                                ),
                                for (final group in TestGroup.values) ...[
                                  SectionTitle(group.label),
                                  for (final test in HardwareTest.inGroup(
                                    group,
                                  ))
                                    _TestRow(
                                      icon: test.icon,
                                      label: test.label,
                                      summary: test.summary,
                                      outcome:
                                          checks.current.results[test]?.outcome,
                                      onTap: () => openTest(context, test),
                                    ),
                                ],
                                const SectionTitle('Performance'),
                                _TestRow(
                                  icon: Icons.bolt_rounded,
                                  label: 'Benchmark and heat test',
                                  summary: 'Speed of chip, memory, and storage',
                                  value: score?.toString(),
                                  onTap: () =>
                                      _open(context, const BenchmarkScreen()),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MatHeader extends StatelessWidget {
  const _MatHeader({
    required this.checks,
    required this.onHistory,
    required this.onReport,
  });

  static const _bytesPerGigabyte = 1e9;
  static const _noBreakSpace = '\u00A0';

  final CheckRepository checks;
  final VoidCallback onHistory;
  final VoidCallback onReport;

  String get _specs {
    final device = checks.device;
    return [
      device.osLabel,
      if (device.ramBytes case final ram?)
        '${(ram / _bytesPerGigabyte).round()} GB memory',
      if (device.storageTotalBytes case final storage?)
        '${(storage / _bytesPerGigabyte).round()} GB usable storage',
    ].map((spec) => spec.replaceAll(' ', _noBreakSpace)).join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final check = checks.current;
    final onMat = context.type.bodyMedium?.copyWith(color: colors.onMatMuted);
    final isDone = check.remaining == 0;
    return ColoredBox(
      color: colors.mat,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, Space.s, 20, Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Tekko',
                        style: context.type.headlineSmall?.copyWith(
                          color: TekkoColors.accent,
                        ),
                      ),
                      // The rest of the row, so large text can wrap the label.
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: onHistory,
                            style: TextButton.styleFrom(
                              foregroundColor: colors.onMat,
                            ),
                            icon: const Icon(Icons.history_rounded),
                            label: const Text('Past checks'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  Text(
                    checks.device.displayName,
                    style: context.type.headlineMedium?.copyWith(
                      color: colors.onMat,
                      fontSize: 32,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(_specs, style: onMat),
                  const SizedBox(height: Space.l),
                  _ProgressStrip(results: check.results),
                  const SizedBox(height: Space.s),
                  Text(check.headline, style: onMat),
                  const SizedBox(height: Space.l),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: isDone
                          ? onReport
                          : () => runGuidedCheck(context),
                      icon: Icon(
                        isDone
                            ? Icons.description_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        isDone
                            ? 'View report'
                            : check.results.isEmpty
                            ? 'Start full check'
                            : 'Continue check',
                      ),
                    ),
                  ),
                  if (!check.isEmpty && !isDone)
                    Center(
                      child: TextButton(
                        onPressed: onReport,
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onMat,
                        ),
                        child: const Text('View report so far'),
                      ),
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

/// One square per test, filled as results come in.
class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({required this.results});

  final Map<HardwareTest, TestResult> results;

  Color? _fill(TestOutcome? outcome) => switch (outcome) {
    TestOutcome.passed => TekkoColors.accent,
    TestOutcome.failed => TekkoColors.faultPixel,
    TestOutcome.skipped || null => null,
  };

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${results.length} of ${HardwareTest.values.length} tests done',
    child: Row(
      spacing: 5,
      children: [
        for (final test in HardwareTest.values)
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      _fill(results[test]?.outcome) ?? context.colors.matLine,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _TestRow extends StatelessWidget {
  const _TestRow({
    required this.icon,
    required this.label,
    required this.summary,
    required this.onTap,
    this.outcome,
    this.value,
  });

  final IconData icon;
  final String label;
  final String summary;
  final VoidCallback onTap;
  final TestOutcome? outcome;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final trailing = value ?? outcome?.label;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.colors.line)),
        ),
        child: Row(
          children: [
            IconTile(icon, outcome: outcome),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.type.titleMedium),
                  Text(summary, style: context.type.bodyMedium),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.s),
              VerdictWord(outcome: outcome, text: trailing),
            ],
            const SizedBox(width: Space.s),
            Icon(Icons.chevron_right_rounded, color: context.colors.inkMuted),
          ],
        ),
      ),
    );
  }
}
