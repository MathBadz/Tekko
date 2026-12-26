// Whether each SIM slot reads its card, and how the mobile signal is.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/radios.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'radio_view_models.dart';

class SimTestScreen extends StatefulWidget {
  const SimTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<SimTestScreen> createState() => _SimTestScreenState();
}

class _SimTestScreenState extends State<SimTestScreen> with OwnsListenables {
  late final _model = own(SimViewModel(AppScope.of(context).platform));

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

  Map<String, String> _measurements() {
    final status = _model.reading;
    if (status == null) return const {};
    return {
      for (final (index, slot) in status.slots.indexed)
        'Slot ${index + 1}': slot.label,
      'Network': ?status.network,
      'Signal': ?status.signal,
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final status = _model.reading;
      return TestScaffold(
        test: HardwareTest.sim,
        guided: widget.guided,
        viewModel: _model,
        canJudge: status?.hasCard ?? false,
        measurements: _measurements,
        instructions:
            'Put in a SIM card, and move it to the other slot if there is '
            'one. A short call is the surest proof the line works.',
        children: [if (status != null) ..._readings(status)],
      );
    },
  );

  List<Widget> _readings(SimStatus status) => [
    if (!status.hasCard) ...[
      const Notice(message: 'No working card yet. Put in a SIM to test.'),
      const SizedBox(height: Space.m),
    ],
    ReadingPanel(
      children: [
        for (final (index, slot) in status.slots.indexed)
          ReadingRow(label: 'Slot ${index + 1}', value: slot.label),
        ReadingRow(label: 'Card from', value: status.carrier),
        ReadingRow(label: 'Connected to', value: status.network),
        ReadingRow(label: 'Signal', value: status.signal),
        ReadingRow(
          label: 'Roaming',
          value: switch (status.isRoaming) {
            null => null,
            true => 'Yes',
            false => 'No',
          },
        ),
      ],
    ),
  ];
}
