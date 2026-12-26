// Tilt and twist the phone until every axis of its motion sensors has answered.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/sensors.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'sensor_view_model.dart';

/// One motion sensor: what to do for each of its axes, and how far counts.
class _Motion {
  const _Motion(this.kind, this.title, this.limit, this.moves);

  final SensorKind kind;
  final String title;
  final double limit;

  /// In the order the sensor reports its axes: across, along, and through the
  /// screen.
  final List<String> moves;
}

const _motions = [
  _Motion(
    SensorKind.accelerometer,
    'Accelerometer',
    DiagnosticsConfig.tiltThreshold,
    ['On its side', 'Standing upright', 'Lying flat'],
  ),
  _Motion(SensorKind.gyroscope, 'Gyroscope', DiagnosticsConfig.turnThreshold, [
    'Tip forward and back',
    'Roll left and right',
    'Spin while flat',
  ]),
];

class MotionTestScreen extends StatefulWidget {
  const MotionTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<MotionTestScreen> createState() => _MotionTestScreenState();
}

class _MotionTestScreenState extends State<MotionTestScreen>
    with OwnsListenables {
  late final _model = own(
    SensorViewModel(AppScope.of(context).platform, [
      for (final motion in _motions) motion.kind,
    ]),
  );
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(_model.stop()),
      onShow: () => unawaited(_model.start()),
    );
    unawaited(_model.start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    disposeOwned();
    super.dispose();
  }

  int _answered(_Motion motion, SensorTrace trace) => [
    for (var axis = 0; axis < motion.moves.length; axis++)
      if (trace.hasPassed(axis, motion.limit)) axis,
  ].length;

  String? _now(SensorTrace? trace) =>
      trace?.values?.map((value) => value.toStringAsFixed(1)).join(', ');

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final traces = _model.reading;
      final fitted = [
        for (final motion in _motions)
          if (traces?[motion.kind] case final trace?) (motion, trace),
      ];
      return TestScaffold(
        test: HardwareTest.motion,
        guided: widget.guided,
        viewModel: _model,
        canJudge:
            fitted.isNotEmpty &&
            fitted.every(
              (entry) => _answered(entry.$1, entry.$2) == entry.$1.moves.length,
            ),
        measurements: () => {
          if (traces != null)
            for (final motion in _motions)
              motion.title: switch (traces[motion.kind]) {
                null => 'Not fitted',
                final trace =>
                  '${_answered(motion, trace)} of ${motion.moves.length} '
                      'directions answered',
              },
        },
        instructions:
            'Lay the phone flat, stand it up, and turn it onto its side. Then '
            'give it a quick twist each way.',
        children: [
          for (final motion in _motions) ...[
            SectionTitle(motion.title),
            if (traces != null && traces[motion.kind] == null)
              Notice(
                message:
                    'Android lists no ${motion.title.toLowerCase()} on this '
                    'phone. Some cheaper models have none.',
              )
            else
              ReadingPanel(
                children: [
                  ReadingRow(label: 'Now', value: _now(traces?[motion.kind])),
                  for (final (axis, move) in motion.moves.indexed)
                    _moveRow(context, motion, axis, move, traces),
                ],
              ),
          ],
        ],
      );
    },
  );

  Widget _moveRow(
    BuildContext context,
    _Motion motion,
    int axis,
    String move,
    Map<SensorKind, SensorTrace>? traces,
  ) {
    final isSeen = traces?[motion.kind]?.hasPassed(axis, motion.limit) ?? false;
    return ReadingRow(
      label: move,
      value: isSeen ? 'Seen' : 'Not yet',
      valueColor: isSeen ? context.colors.pass : context.colors.inkMuted,
    );
  }
}
