// Benchmark start page, progress, and results.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/benchmark/benchmark_report.dart';
import '../../core/app_scope.dart';
import '../../core/test_icons.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import 'benchmark_view_model.dart';
import 'rendering_scene.dart';
import 'sustained_screen.dart';

class BenchmarkScreen extends StatefulWidget {
  const BenchmarkScreen({super.key});

  @override
  State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends State<BenchmarkScreen>
    with OwnsListenables {
  late final BenchmarkViewModel _model;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _model = own(
      BenchmarkViewModel(
        scope.platform,
        checks: scope.checks,
        compute: scope.compute,
        storage: scope.storage,
      ),
    );
    unawaited(_model.loadConditions());
  }

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => Scaffold(
      appBar: AppBar(),
      body: _model.isRunning
          ? _RunningView(model: _model)
          : _IdleView(model: _model),
    ),
  );
}

class _IdleView extends StatelessWidget {
  const _IdleView({required this.model});

  final BenchmarkViewModel model;

  @override
  Widget build(BuildContext context) {
    final report = model.report;
    final notes = report?.warnings ?? model.cautions;
    return PageBody(
      children: [
        Semantics(
          header: true,
          child: Text('Benchmark', style: context.type.headlineMedium),
        ),
        const SizedBox(height: Space.s),
        if (report == null)
          Text(
            'Measures the processor, memory, storage, and drawing speed. It takes '
            'about a minute. Leave the phone alone while it runs.',
            style: context.type.bodyLarge,
          )
        else ...[
          Text(
            '${report.overallScore ?? '--'}',
            style: context.type.displayLarge,
          ),
          const SizedBox(height: Space.xs),
          Text(
            'Overall score. Higher is better, and twice the score means twice the '
            'speed. Only compare it with other Tekko scores.',
            style: context.type.bodyMedium,
          ),
        ],
        const SizedBox(height: Space.l),
        if (model.problem case final problem?) ...[
          Notice(message: problem),
          const SizedBox(height: Space.m),
        ],
        if (notes.isNotEmpty) ...[
          Notice(message: notes.join('\n')),
          const SizedBox(height: Space.m),
        ],
        if (report != null) BenchmarkBreakdown(report: report),
        const SizedBox(height: Space.m),
        FilledButton.icon(
          onPressed: model.run,
          icon: const Icon(Icons.bolt_rounded),
          label: Text(report == null ? 'Start benchmark' : 'Run again'),
        ),
        const SectionTitle('Heat test'),
        Text(
          'Keeps the processor busy for several minutes to show if the phone '
          'slows down as it warms up. Useful after replacing a battery, a back '
          'cover, or thermal paste.',
          style: context.type.bodyMedium,
        ),
        const SizedBox(height: Space.m),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SustainedScreen()),
          ),
          icon: const Icon(Icons.local_fire_department_rounded),
          label: const Text('Open heat test'),
        ),
      ],
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({required this.model});

  final BenchmarkViewModel model;

  @override
  Widget build(BuildContext context) {
    if (model.needsRenderingScene) {
      return RenderingScene(onFinished: model.completeRendering);
    }
    return PageBody(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            model.category?.label ?? 'Getting ready',
            style: context.type.headlineMedium,
          ),
        ),
        const SizedBox(height: Space.s),
        Text(model.step, style: context.type.bodyLarge),
        const SizedBox(height: Space.l),
        LinearProgressIndicator(value: model.progress, minHeight: 10),
        const SizedBox(height: Space.l),
        ReadingPanel(
          children: [
            for (final category in BenchmarkCategory.values)
              ReadingRow(
                label: category.label,
                value: category == model.category
                    ? 'Measuring'
                    : '${model.liveScore(category) ?? 'Waiting'}',
              ),
          ],
        ),
        const SizedBox(height: Space.l),
        OutlinedButton.icon(
          onPressed: model.cancel,
          icon: const Icon(Icons.close_rounded),
          label: const Text('Stop'),
        ),
      ],
    );
  }
}

/// Category scores that expand to show each measurement.
class BenchmarkBreakdown extends StatelessWidget {
  const BenchmarkBreakdown({super.key, required this.report});

  final BenchmarkReport report;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final category in BenchmarkCategory.values)
          if (report.readings[category] case final metrics?)
            ExpansionTile(
              shape: const Border(),
              leading: Icon(category.icon, color: context.colors.inkMuted),
              title: Text(category.label, style: context.type.titleMedium),
              subtitle: Text(category.summary, style: context.type.bodyMedium),
              trailing: Text(
                '${report.categoryScore(category)}',
                style: context.type.titleLarge,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              children: [
                for (final metric in metrics)
                  ReadingRow(
                    label: metric.label,
                    value:
                        '${_format(metric.value)} ${metric.unit}, '
                        '±${metric.variation.toStringAsFixed(1)}%',
                  ),
              ],
            ),
      ],
    ),
  );

  static String _format(double value) =>
      value >= 100 ? value.round().toString() : value.toStringAsFixed(1);
}
