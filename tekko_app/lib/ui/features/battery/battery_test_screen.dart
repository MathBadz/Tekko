// Battery health from what the phone reports, and a short test under load.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../../domain/models/battery.dart';
import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'battery_report.dart';
import 'battery_view_model.dart';

class BatteryTestScreen extends StatefulWidget {
  const BatteryTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<BatteryTestScreen> createState() => _BatteryTestScreenState();
}

class _BatteryTestScreenState extends State<BatteryTestScreen>
    with OwnsListenables {
  late final BatteryViewModel _model;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _model = own(
      BatteryViewModel(
        scope.platform,
        compute: scope.compute,
        workers: scope.checks.device.cores,
      ),
    );
    // With the screen off the load and the readings mean nothing.
    _lifecycle = AppLifecycleListener(onHide: _model.cancel);
    unawaited(_model.start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    disposeOwned();
    super.dispose();
  }

  String _clock(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final reading = _model.reading;
      final health = reading?.healthPercent;
      final result = _model.result;
      return TestScaffold(
        test: HardwareTest.battery,
        guided: widget.guided,
        viewModel: _model,
        canJudge: reading != null && !reading.hasFault,
        measurements: () => batteryMeasurements(reading, result),
        instructions:
            'Check the readings, then unplug the charger and run the load test.',
        children: [
          if (health != null) ...[
            Text('${health.round()}%', style: context.type.displayLarge),
            Text(
              'of its designed capacity, estimated',
              style: context.type.bodyMedium,
            ),
            const SizedBox(height: Space.m),
          ],
          ReadingPanel(children: _rows(reading)),
          const SizedBox(height: Space.m),
          if (reading != null && reading.hasFault) ...[
            Notice(
              message:
                  'Android reports this battery as '
                  '"${reading.health!.label}", so it cannot pass.',
            ),
            const SizedBox(height: Space.m),
          ] else if (reading != null && reading.isWorn) ...[
            const Notice(
              message:
                  'Below ${DiagnosticsConfig.batteryWornPercent}%, the usual '
                  'point to replace a battery.',
            ),
            const SizedBox(height: Space.m),
          ],
          if (_model.isRunning) ...[
            LinearProgressIndicator(value: _model.progress),
            const SizedBox(height: Space.s),
            Text(
              '${_clock(_model.remaining)} left',
              style: context.type.bodyMedium,
            ),
            const SizedBox(height: Space.m),
            OutlinedButton.icon(
              onPressed: _model.cancel,
              icon: const Icon(Icons.close_rounded),
              label: const Text('Stop'),
            ),
          ] else ...[
            if (_model.stoppedBecause case final why?) ...[
              Notice(message: why),
              const SizedBox(height: Space.m),
            ],
            if (_model.blocker case final blocker?) ...[
              Text(blocker, style: context.type.bodyLarge),
              const SizedBox(height: Space.s),
            ],
            OutlinedButton.icon(
              onPressed: reading != null && _model.blocker == null
                  ? _model.runLoad
                  : null,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                result == null ? 'Start load test' : 'Run load test again',
              ),
            ),
          ],
          if (result != null) ...[
            SectionTitle('Under load, ${_clock(result.took)}'),
            ReadingPanel(
              children: [
                for (final (label, value) in loadRows(result))
                  ReadingRow(label: label, value: value),
              ],
            ),
          ],
          const SizedBox(height: Space.m),
          Text(
            'Health is worked out from what the battery reports, so treat it '
            'as a guide.',
            style: context.type.bodyMedium,
          ),
        ],
      );
    },
  );

  List<Widget> _rows(BatteryReading? reading) => [
    for (final (label, value) in [
      ('Android says', reading?.health?.label),
      ('Charge', reading?.percent == null ? null : '${reading!.percent}%'),
      ('Full charge now', formatMah(reading?.fullChargeMah)),
      ('Designed for', formatMah(reading?.designMah)),
      ('Charge cycles', reading?.cycleCount?.toString()),
      ('Temperature', formatCelsius(reading?.celsius)),
      ('Voltage', formatVolts(reading?.volts)),
      (
        reading?.isPlugged ?? false ? 'Charging at' : 'Draining at',
        formatWatts(reading?.watts),
      ),
    ])
      ReadingRow(label: label, value: value),
  ];
}
