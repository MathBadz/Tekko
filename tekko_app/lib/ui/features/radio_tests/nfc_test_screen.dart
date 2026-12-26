// Tap a card or tag on the back of the phone and see that it is noticed.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'radio_view_models.dart';

class NfcTestScreen extends StatefulWidget {
  const NfcTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<NfcTestScreen> createState() => _NfcTestScreenState();
}

class _NfcTestScreenState extends State<NfcTestScreen> with OwnsListenables {
  late final _model = own(NfcViewModel(AppScope.of(context).platform));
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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final status = _model.reading;
      final taps = status?.taps ?? 0;
      return TestScaffold(
        test: HardwareTest.nfc,
        guided: widget.guided,
        viewModel: _model,
        canJudge: taps > 0,
        measurements: () => {if (status != null) 'Cards noticed': '$taps'},
        instructions:
            'Hold a bank card, transit card, or tag flat against the back of '
            'the phone. Nothing is read from it.',
        children: [
          if (status != null && !status.isEnabled) ...[
            const Notice(
              message: 'NFC is off. Turn it on in the phone settings.',
            ),
            const SizedBox(height: Space.m),
          ],
          if (status != null)
            ReadingPanel(
              children: [
                ReadingRow(
                  label: 'NFC',
                  value: status.isEnabled ? 'On' : 'Off',
                ),
                ReadingRow(label: 'Cards noticed', value: '$taps'),
                ReadingRow(label: 'Last card type', value: status.kind),
              ],
            ),
        ],
      );
    },
  );
}
