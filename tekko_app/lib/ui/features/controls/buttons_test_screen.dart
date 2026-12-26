// Asks for each side button to be pressed and ticks off the ones that answer.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/phone_button.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'buttons_view_model.dart';

class ButtonsTestScreen extends StatefulWidget {
  const ButtonsTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<ButtonsTestScreen> createState() => _ButtonsTestScreenState();
}

class _ButtonsTestScreenState extends State<ButtonsTestScreen>
    with OwnsListenables {
  late final _model = own(ButtonsViewModel(AppScope.of(context).platform));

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

  String _state(PhoneButton button) =>
      _model.hasPressed(button) ? 'Pressed' : 'Not pressed yet';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => TestScaffold(
      test: HardwareTest.buttons,
      guided: widget.guided,
      viewModel: _model,
      canJudge: _model.allPressed,
      measurements: () => {
        for (final button in PhoneButton.values)
          button.label: _model.hasPressed(button) ? 'Pressed' : 'Not detected',
      },
      instructions:
          'Press volume up and volume down. Then press power to turn the '
          'screen off, press it again, and unlock to come back.',
      children: [
        ReadingPanel(
          children: [
            for (final button in PhoneButton.values)
              ReadingRow(
                label: button.label,
                value: _state(button),
                valueColor: _model.hasPressed(button)
                    ? context.colors.pass
                    : context.colors.inkMuted,
              ),
          ],
        ),
      ],
    ),
  );
}
