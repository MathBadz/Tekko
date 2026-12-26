// What the charging port is delivering, and a check for a loose plug.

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
import '../battery/battery_report.dart';
import 'charging_view_model.dart';

class ChargingTestScreen extends StatefulWidget {
  const ChargingTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<ChargingTestScreen> createState() => _ChargingTestScreenState();
}

class _ChargingTestScreenState extends State<ChargingTestScreen>
    with OwnsListenables {
  late final _model = own(ChargingViewModel(AppScope.of(context).platform));

  @override
  void initState() {
    super.initState();
    unawaited(_model.start());
  }

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  String? _milliamps(double? value) =>
      value == null ? null : '${value.round()} mA';

  String? get _wiggleResult => switch (_model.drops) {
    null => null,
    0 => 'Stayed connected',
    1 => 'Lost power once',
    final drops => 'Lost power $drops times',
  };

  Map<String, String> _measurements() {
    final reading = _model.reading;
    return {
      'Power from': ?reading?.source?.label,
      if (reading != null && reading.hasCablePower) ...{
        'Current into battery': ?_milliamps(reading.milliamps),
        'Power into battery': ?formatWatts(reading.watts),
      },
      'Wiggle check': ?_wiggleResult,
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final reading = _model.reading;
      final hasCable = reading?.hasCablePower ?? false;
      return TestScaffold(
        test: HardwareTest.chargingPort,
        guided: widget.guided,
        viewModel: _model,
        canJudge: _model.sawCable,
        measurements: _measurements,
        instructions:
            'Plug a charger into the phone, then run the wiggle check while '
            'gently moving the plug.',
        children: [
          if (reading != null && !reading.isPlugged) ...[
            const Notice(
              message:
                  'No charger detected. If plugging one in changes nothing, '
                  'try another cable and charger before blaming the port.',
            ),
            const SizedBox(height: Space.m),
          ] else if (reading?.source == PowerSource.wireless) ...[
            const Notice(
              message:
                  'This is wireless charging. Plug in a cable to test the '
                  'port.',
            ),
            const SizedBox(height: Space.m),
          ],
          ReadingPanel(
            children: [
              ReadingRow(label: 'Power from', value: reading?.source?.label),
              ReadingRow(label: 'Battery', value: reading?.chargeState?.label),
              ReadingRow(
                label: 'Charge',
                value: reading?.percent == null ? null : '${reading!.percent}%',
              ),
              ReadingRow(
                label: hasCable ? 'Current into battery' : 'Current',
                value: _milliamps(reading?.milliamps),
              ),
              ReadingRow(label: 'Voltage', value: formatVolts(reading?.volts)),
            ],
          ),
          const SizedBox(height: Space.m),
          if (_model.isWiggling) ...[
            LinearProgressIndicator(value: _model.wiggleProgress),
            const SizedBox(height: Space.s),
            Text(
              'Move the plug gently. ${_model.wiggleLeft.inSeconds} s left.',
              style: context.type.bodyLarge,
            ),
          ] else
            OutlinedButton.icon(
              onPressed: hasCable ? _model.wiggle : null,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start wiggle check'),
            ),
          if (_wiggleResult case final result?) ...[
            const SizedBox(height: Space.m),
            ReadingPanel(
              children: [
                ReadingRow(
                  label:
                      'Over ${DiagnosticsConfig.wiggleLength.inSeconds} '
                      'seconds',
                  value: result,
                  valueColor: _model.drops == 0
                      ? context.colors.pass
                      : context.colors.fail,
                ),
              ],
            ),
          ],
          if ((_model.drops ?? 0) > 0) ...[
            const SizedBox(height: Space.m),
            const Notice(
              message:
                  'Try another cable. If power still cuts out, the port is '
                  'loose or dirty.',
            ),
          ],
          const SizedBox(height: Space.m),
          Text(
            'A nearly full battery draws very little current, so a low figure '
            'then is normal.',
            style: context.type.bodyMedium,
          ),
        ],
      );
    },
  );
}
