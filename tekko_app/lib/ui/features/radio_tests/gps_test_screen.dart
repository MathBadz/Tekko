// Satellites in view and how long the first position fix takes.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'radio_view_models.dart';

class GpsTestScreen extends StatefulWidget {
  const GpsTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<GpsTestScreen> createState() => _GpsTestScreenState();
}

class _GpsTestScreenState extends State<GpsTestScreen> with OwnsListenables {
  late final _model = own(GpsViewModel(AppScope.of(context).platform));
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

  Map<String, String> _measurements() {
    final status = _model.reading;
    if (status == null) return const {};
    return {
      if (status.satellitesSeen case final seen?) 'Satellites in view': '$seen',
      'First fix': status.hasFix ? '${status.secondsToFix} s' : 'None',
      if (status.accuracyMeters case final metres?)
        'Accurate to': '${metres.round()} m',
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final status = _model.reading;
      final strongest = status?.strongestSignal;
      final accuracy = status?.accuracyMeters;
      return TestScaffold(
        test: HardwareTest.gps,
        guided: widget.guided,
        viewModel: _model,
        canJudge: status?.hasSignal ?? false,
        measurements: _measurements,
        instructions:
            'Stand by a window or go outside. The first fix can take a few '
            'minutes. Your position is never saved.',
        children: [
          if (status != null && !status.isEnabled) ...[
            const Notice(
              message:
                  'Location is switched off. Turn it on in the phone settings.',
            ),
            const SizedBox(height: Space.m),
          ],
          if (status != null)
            ReadingPanel(
              children: [
                ReadingRow(
                  label: 'Satellites in view',
                  value: status.satellitesSeen?.toString(),
                ),
                ReadingRow(
                  label: 'Used for position',
                  value: status.satellitesUsed?.toString(),
                ),
                ReadingRow(
                  label: 'Strongest signal',
                  value: strongest == null
                      ? null
                      : '${strongest.round()} dB-Hz',
                ),
                ReadingRow(
                  label: 'First fix',
                  value: status.hasFix
                      ? '${status.secondsToFix} s'
                      : 'Searching',
                  valueColor: status.hasFix ? context.colors.pass : null,
                ),
                ReadingRow(
                  label: 'Accurate to',
                  value: accuracy == null ? null : '${accuracy.round()} m',
                ),
              ],
            ),
        ],
      );
    },
  );
}
