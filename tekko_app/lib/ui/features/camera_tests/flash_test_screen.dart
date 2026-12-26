// Switches the flash on and asks the technician whether it lit properly.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/test_scaffold.dart';
import 'camera_view_models.dart';

class FlashTestScreen extends StatefulWidget {
  const FlashTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<FlashTestScreen> createState() => _FlashTestScreenState();
}

class _FlashTestScreenState extends State<FlashTestScreen>
    with OwnsListenables {
  late final _model = own(FlashViewModel(AppScope.of(context).platform));
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(_model.turnOff()),
    );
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
    builder: (context, _) => TestScaffold(
      test: HardwareTest.flash,
      guided: widget.guided,
      viewModel: _model,
      canJudge: _model.wasOn,
      measurements: () => {if (_model.wasOn) 'Flash switched on': 'Yes'},
      instructions:
          'Turn the flash on and look at the back of the phone. It should be '
          'bright and even, without flickering.',
      children: [
        OutlinedButton.icon(
          onPressed: _model.toggle,
          icon: Icon(
            _model.isOn
                ? Icons.flashlight_off_rounded
                : Icons.flashlight_on_rounded,
          ),
          label: Text(_model.isOn ? 'Turn flash off' : 'Turn flash on'),
        ),
      ],
    ),
  );
}
