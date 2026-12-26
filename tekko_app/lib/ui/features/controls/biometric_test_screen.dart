// Tries the fingerprint or face sensor with Android's own unlock prompt.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/biometric.dart';
import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'biometric_view_model.dart';

class BiometricTestScreen extends StatefulWidget {
  const BiometricTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<BiometricTestScreen> createState() => _BiometricTestScreenState();
}

class _BiometricTestScreenState extends State<BiometricTestScreen>
    with OwnsListenables {
  late final _model = own(BiometricViewModel(AppScope.of(context).platform));
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A finger may have been added in Settings while the app was away.
    _lifecycle = AppLifecycleListener(
      onShow: () => unawaited(_model.refresh()),
    );
    unawaited(_model.refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    disposeOwned();
    super.dispose();
  }

  String? _yesNo(bool? value) => value == null ? null : (value ? 'Yes' : 'No');

  String? _outcome(UnlockAttempt? attempt) {
    if (attempt == null) return null;
    if (attempt.isAccepted) return 'Accepted';
    if (attempt.rejections > 0) return 'Read, not recognised';
    return 'Stopped before a read';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final status = _model.status;
      final attempt = _model.attempt;
      final canTry = status?.canTry ?? false;
      return TestScaffold(
        test: HardwareTest.biometrics,
        guided: widget.guided,
        viewModel: _model,
        canJudge: attempt?.didSenseSomething ?? false,
        measurements: () => {
          'Unlock try': ?_outcome(attempt),
          if (attempt != null && attempt.rejections > 0)
            'Not recognised': '${attempt.rejections}',
        },
        instructions:
            'Try a finger or face that is set up on this phone. Android '
            'chooses the sensor, and keeps some face unlock to itself.',
        children: [
          if (status?.state == BiometricState.noneEnrolled) ...[
            Notice(
              message:
                  'No finger or face is set up, so the sensor cannot be '
                  'tried. Add one, then come back.',
              actionLabel: 'Open security settings',
              onAction: _model.openSecuritySettings,
            ),
            const SizedBox(height: Space.m),
          ],
          ReadingPanel(
            children: [
              ReadingRow(
                label: 'Fingerprint reader',
                value: _yesNo(status?.hasFingerprint),
              ),
              ReadingRow(label: 'Face sensor', value: _yesNo(status?.hasFace)),
              ReadingRow(label: 'Sensor', value: status?.state?.label),
              ReadingRow(label: 'Last try', value: _outcome(attempt)),
            ],
          ),
          if (attempt?.message case final message?) ...[
            const SizedBox(height: Space.m),
            Notice(message: message),
          ],
          const SizedBox(height: Space.m),
          OutlinedButton.icon(
            onPressed: canTry && !_model.isWaiting ? _model.tryUnlock : null,
            icon: const Icon(Icons.fingerprint_rounded),
            label: Text(attempt == null ? 'Try unlock' : 'Try again'),
          ),
        ],
      );
    },
  );
}
