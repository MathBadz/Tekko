// Memory, processor, battery, and network as they are right now.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../../domain/format.dart';
import '../../../domain/models/device_details.dart';
import '../../../domain/models/device_info.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/trend_chart.dart';
import '../../core/widgets.dart';
import '../battery/battery_report.dart';
import 'live_view_model.dart';

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with OwnsListenables {
  late final LiveViewModel _model;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _model = own(LiveViewModel(AppScope.of(context).platform));
    _lifecycle = AppLifecycleListener(
      onHide: _model.pause,
      onShow: _model.resume,
    );
    unawaited(_model.start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    disposeOwned();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Live stats')),
      body: PageBody(
        children: [
          if (_model.problem case final problem?) Notice(message: problem),
          if (_model.latest != null) ...[
            _memory(),
            _processor(),
            _battery(),
            _network(),
            const SizedBox(height: Space.m),
            Text(
              'Android keeps each app from seeing the others, so there is no '
              'list of running apps.',
              style: context.type.bodyMedium,
            ),
          ],
        ],
      ),
    ),
  );

  Widget _memory() {
    final stats = _model.latest!.stats;
    final share = stats.memoryUsedShare;
    final used = stats.usedRamBytes;
    final total = stats.totalRamBytes;
    return _Meter(
      title: 'Memory',
      value: share == null ? null : '${(share * 100).round()}%',
      detail: used == null || total == null
          ? null
          : '${formatBytes(used)} of ${formatBytes(total)} in use',
      values: [for (final each in _model.history) each.stats.memoryUsedShare],
      ceiling: 1,
    );
  }

  Widget _processor() {
    final stats = _model.latest!.stats;
    final topKhz = stats.cores.fold(
      0,
      (top, core) => math.max(top, core.maxKhz ?? 0),
    );
    final heat = stats.thermalLevel;
    final speeds = [
      for (final each in _model.history) each.stats.averageKhz?.toDouble(),
    ];
    return _Meter(
      title: 'Processor speed',
      value: formatClock(stats.averageKhz),
      detail: heat == ThermalLevel.unknown ? null : 'Heat: ${heat.label}',
      values: speeds,
      // Without a true top speed, the fastest seen so far stands in.
      ceiling: topKhz > 0
          ? topKhz.toDouble()
          : speeds.nonNulls.fold(0, math.max),
      children: [
        for (final (index, core) in stats.cores.indexed)
          _CoreBar(number: index + 1, core: core),
      ],
    );
  }

  Widget _battery() {
    final battery = _model.latest!.battery;
    final watts = [for (final each in _model.history) each.battery.watts];
    return _Meter(
      title: battery.isPlugged ? 'Charging' : 'Battery draw',
      value: formatWatts(battery.watts),
      detail: [
        if (battery.percent != null) '${battery.percent}%',
        ?formatCelsius(battery.celsius),
      ].join('  ·  '),
      values: watts,
      // At least a few watts, so a quiet phone does not look busy.
      ceiling: watts.nonNulls.fold(5, math.max),
    );
  }

  Widget _network() {
    final latest = _model.latest!;
    final down = [for (final each in _model.history) each.downPerSecond];
    final received = latest.downPerSecond;
    final sent = latest.upPerSecond;
    return _Meter(
      title: 'Network, downloading',
      value: received == null ? null : formatRate(received),
      detail: sent == null ? null : 'Uploading ${formatRate(sent)}',
      values: down,
      // At least 100 KB/s, so background chatter stays near the floor.
      ceiling: down.nonNulls.fold(100000, math.max),
    );
  }
}

/// One figure, large, above its last minute.
class _Meter extends StatelessWidget {
  const _Meter({
    required this.title,
    required this.value,
    required this.detail,
    required this.values,
    required this.ceiling,
    this.children = const [],
  });

  final String title;
  final String? value;
  final String? detail;
  final List<double?> values;
  final double ceiling;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.m),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.type.titleMedium),
                  Text(
                    value ?? ReadingRow.unavailable,
                    style: value == null
                        ? context.type.bodyMedium
                        : context.type.displaySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                  ),
                  if (detail case final detail? when detail.isNotEmpty)
                    Text(detail, style: context.type.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: Space.s),
            TrendChart(
              values: values,
              slots: DiagnosticsConfig.liveHistory,
              ceiling: ceiling,
            ),
            if (children.isNotEmpty) const SizedBox(height: Space.s),
            ...children,
          ],
        ),
      ),
    ),
  );
}

/// How fast one core is running against the most it can do.
class _CoreBar extends StatelessWidget {
  const _CoreBar({required this.number, required this.core});

  final int number;
  final CpuCore core;

  @override
  Widget build(BuildContext context) {
    final now = core.currentKhz;
    final top = core.maxKhz;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text('Core $number', style: context.type.bodySmall),
            ),
            Expanded(
              flex: 4,
              // No bar without both figures: an empty one would read as idle.
              child: now == null || top == null
                  ? const SizedBox.shrink()
                  : ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: math.min(now / top, 1),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                formatClock(now) ?? ReadingRow.unavailable,
                textAlign: TextAlign.end,
                style: context.type.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
