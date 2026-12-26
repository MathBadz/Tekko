// Borrows part of the free memory and checks that it holds what is written.

import 'dart:ffi';

import 'package:flutter/material.dart';

import '../../../domain/diagnostics/memory_pattern.dart';
import '../../../domain/format.dart';
import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'integrity_report.dart';
import 'integrity_view_model.dart';

class RamTestScreen extends StatefulWidget {
  const RamTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<RamTestScreen> createState() => _RamTestScreenState();
}

class _RamTestScreenState extends State<RamTestScreen> with OwnsListenables {
  late final _model = own(IntegrityViewModel(AppScope.of(context).platform));
  int? get _testBytes => memoryTestBytes(
    _model.conditions?.availableRamBytes,
    is32Bit: sizeOf<IntPtr>() == 4,
  );

  @override
  void initState() {
    super.initState();
    _model.loadConditions();
  }

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  Future<void> _run() async {
    await _model.loadConditions();
    if (!mounted) return;
    final bytes = _testBytes;
    if (bytes == null) return;
    final check = AppScope.of(context).memoryCheck;
    await _model.run((token) => check.run(bytes, token));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final total = AppScope.of(context).checks.device.ramBytes;
      final available = _model.conditions?.availableRamBytes;
      final bytes = _testBytes;
      final result = _model.result;
      return TestScaffold(
        test: HardwareTest.ram,
        guided: widget.guided,
        viewModel: _model,
        // A run that found faults can only be failed or skipped.
        canJudge: result?.passed ?? false,
        measurements: () => integrityMeasurements(result),
        instructions:
            'Close other apps first, so more memory is free to test. Keep '
            'Tekko open until it finishes.',
        children: [
          ReadingPanel(
            children: [
              ReadingRow(
                label: 'Memory in this phone',
                value: total == null ? null : formatBytes(total),
              ),
              ReadingRow(
                label: 'Free right now',
                value: available == null ? null : formatBytes(available),
              ),
              ReadingRow(
                label: 'Will be tested',
                value: bytes == null ? 'Too little free' : formatBytes(bytes),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          if (!_model.isRunning) ...[
            if (_model.isLoaded && bytes == null) ...[
              const Notice(
                message: 'Too little memory is free. Close other apps.',
              ),
              const SizedBox(height: Space.m),
            ],
            OutlinedButton.icon(
              onPressed: _model.isLoaded && bytes != null ? _run : null,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(result == null ? 'Start' : 'Run again'),
            ),
            const SizedBox(height: Space.l),
          ],
          IntegrityOutcome(
            model: _model,
            limits:
                'This checks only the memory Tekko could borrow. The system '
                'keeps the rest, so a pass does not clear every chip.',
          ),
        ],
      );
    },
  );
}
