// Cover the sensor, uncover it, and see that it noticed both.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/sensors.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'sensor_view_model.dart';

class ProximityTestScreen extends StatefulWidget {
  const ProximityTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<ProximityTestScreen> createState() => _ProximityTestScreenState();
}

class _ProximityTestScreenState extends State<ProximityTestScreen>
    with OwnsListenables {
  late final _model = own(
    SensorViewModel(AppScope.of(context).platform, const [
      SensorKind.proximity,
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

  String _seen(bool isSeen) => isSeen ? 'Yes' : 'Not yet';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final traces = _model.reading;
      final trace = traces?[SensorKind.proximity];
      final isNear = trace?.isNear;
      final isMissing = traces != null && trace == null;
      final hasBoth = (trace?.hasBeenNear ?? false) && trace!.hasBeenFar;
      return TestScaffold(
        test: HardwareTest.proximity,
        guided: widget.guided,
        viewModel: _model,
        canJudge: hasBoth,
        measurements: () => {
          if (trace?.values != null)
            'Proximity sensor': hasBoth
                ? 'Noticed being covered'
                : 'Did not change',
        },
        instructions:
            'Cover the top of the screen, near the earpiece, with your hand. '
            'Then take it away.',
        children: [
          if (isMissing)
            const Notice(
              message:
                  'Android lists no proximity sensor on this phone. Make a '
                  'call: the screen should go dark at your ear.',
            )
          else ...[
            if (isNear != null) ...[
              Text(isNear ? 'Near' : 'Far', style: context.type.displayLarge),
              const SizedBox(height: Space.m),
            ],
            ReadingPanel(
              children: [
                ReadingRow(
                  label: 'Sensor value',
                  value: trace?.values == null
                      ? null
                      : '${trace!.values!.first.toStringAsFixed(1)} cm',
                ),
                ReadingRow(
                  label: 'Saw it covered',
                  value: _seen(trace?.hasBeenNear ?? false),
                ),
                ReadingRow(
                  label: 'Saw it uncovered',
                  value: _seen(trace?.hasBeenFar ?? false),
                ),
              ],
            ),
          ],
        ],
      );
    },
  );
}
