// Heat test: performance over time, plotted as it happens.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/benchmark/benchmark_config.dart';
import '../../../domain/benchmark/benchmark_report.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import 'sustained_view_model.dart';

class SustainedScreen extends StatefulWidget {
  const SustainedScreen({super.key});

  @override
  State<SustainedScreen> createState() => _SustainedScreenState();
}

class _SustainedScreenState extends State<SustainedScreen>
    with OwnsListenables {
  late final SustainedViewModel _model;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _model = own(
      SustainedViewModel(
        scope.platform,
        checks: scope.checks,
        compute: scope.compute,
      ),
    );
  }

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  String _clock(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final conditions = _model.conditions;
      final stability = _model.isRunning
          ? null
          : _model.saved?.stabilityPercent;
      return Scaffold(
        appBar: AppBar(),
        body: PageBody(
          children: [
            Semantics(
              header: true,
              child: Text('Heat test', style: context.type.headlineMedium),
            ),
            const SizedBox(height: Space.s),
            Text(
              'Unplug the charger and take off the case. The phone will get '
              'warm; stop if it is too hot to hold.',
              style: context.type.bodyLarge,
            ),
            const SizedBox(height: Space.l),
            if (_model.problem case final problem?) ...[
              Notice(message: problem),
              const SizedBox(height: Space.m),
            ],
            if (stability != null) ...[
              Text('${stability.round()}%', style: context.type.displayLarge),
              const SizedBox(height: Space.xs),
              Text(
                describeStability(stability),
                style: context.type.titleLarge,
              ),
              const SizedBox(height: Space.xs),
              Text(
                'The slowest ${BenchmarkConfig.sustainedLoop.inSeconds} seconds '
                'as a share of the fastest. A drop that stays low points to '
                'heat. A short dip is usually another app.',
                style: context.type.bodyMedium,
              ),
              const SizedBox(height: Space.l),
            ],
            if (_model.loops.isNotEmpty || _model.isRunning) ...[
              SustainedChart(
                loops: _model.loops,
                plannedLoops: _model.isRunning ? _model.plannedLoops : null,
              ),
              const SizedBox(height: Space.m),
            ],
            if (_model.isRunning) ...[
              ReadingPanel(
                children: [
                  ReadingRow(
                    label: 'Time left',
                    value: _clock(_model.remaining),
                  ),
                  ReadingRow(
                    label: 'Heat',
                    value: conditions?.thermalLevel.label,
                  ),
                  ReadingRow(
                    label: 'Battery temperature',
                    value: conditions?.batteryCelsius == null
                        ? null
                        : '${conditions!.batteryCelsius!.toStringAsFixed(1)} °C',
                  ),
                ],
              ),
              const SizedBox(height: Space.l),
              OutlinedButton.icon(
                onPressed: _model.cancel,
                icon: const Icon(Icons.close_rounded),
                label: const Text('Stop'),
              ),
            ] else ...[
              Wrap(
                spacing: Space.s,
                children: [
                  for (final choice in BenchmarkConfig.sustainedChoices)
                    ChoiceChip(
                      label: Text('${choice.inMinutes} min'),
                      selected: _model.length == choice,
                      onSelected: (_) => _model.choose(choice),
                    ),
                ],
              ),
              const SizedBox(height: Space.m),
              FilledButton.icon(
                onPressed: _model.run,
                icon: const Icon(Icons.local_fire_department_rounded),
                label: Text(
                  stability == null ? 'Start heat test' : 'Run again',
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Speed in each loop as a share of the best loop so far.
class SustainedChart extends StatelessWidget {
  const SustainedChart({super.key, required this.loops, this.plannedLoops});

  final List<double> loops;

  /// Fixes the width of the time axis while a run is in progress.
  final int? plannedLoops;

  @override
  Widget build(BuildContext context) {
    final stability = SustainedReport(
      recordedAt: DateTime(0),
      loops: loops,
    ).stabilityPercent;
    final minutes =
        (BenchmarkConfig.sustainedLoop *
                math.max(plannedLoops ?? loops.length, 1))
            .inSeconds /
        60;
    return Semantics(
      label: 'Speed over time',
      value: stability == null
          ? 'Collecting data'
          : 'Lowest point ${stability.round()}% of the best',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Speed, % of best', style: context.type.bodyMedium),
            const SizedBox(height: Space.s),
            SizedBox(
              height: 180,
              width: double.infinity,
              child: CustomPaint(
                painter: _ChartPainter(
                  loops: loops,
                  slots: math.max(plannedLoops ?? loops.length, 2),
                  colors: context.colors,
                  labelStyle: context.type.labelMedium!.copyWith(
                    color: context.colors.inkMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Start', style: context.type.bodyMedium),
                Text(
                  '${minutes.toStringAsFixed(minutes % 1 == 0 ? 0 : 1)} min',
                  style: context.type.bodyMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.loops,
    required this.slots,
    required this.colors,
    required this.labelStyle,
  });

  static const _gridLines = [0.0, 0.5, 1.0];
  static const _labelWidth = 40.0;

  final List<double> loops;
  final int slots;
  final TekkoColors colors;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(_labelWidth, 8, size.width, size.height - 8);
    final grid = Paint()..color = colors.line;
    for (final level in _gridLines) {
      final y = plot.bottom - plot.height * level;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      final label = TextPainter(
        text: TextSpan(text: '${(level * 100).round()}', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(0, y - label.height / 2));
      label.dispose();
    }
    if (loops.isEmpty) return;

    final best = loops.reduce(math.max);
    Offset point(int index) => Offset(
      plot.left + plot.width * index / (slots - 1),
      plot.bottom - plot.height * (loops[index] / best),
    );
    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < loops.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawRect(
        Rect.fromCircle(center: point(loops.length - 1), radius: 5),
        Paint()..color = colors.ink,
      );
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      loops != oldDelegate.loops ||
      slots != oldDelegate.slots ||
      colors != oldDelegate.colors;
}
