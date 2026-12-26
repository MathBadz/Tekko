// Saves a large test file and checks that it reads back unchanged.

import 'package:flutter/material.dart';

import '../../../domain/diagnostics/diagnostics_config.dart';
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

class StorageTestScreen extends StatefulWidget {
  const StorageTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<StorageTestScreen> createState() => _StorageTestScreenState();
}

class _StorageTestScreenState extends State<StorageTestScreen>
    with OwnsListenables {
  late final _model = own(IntegrityViewModel(AppScope.of(context).platform));
  int _wanted = DiagnosticsConfig.storageDefaultBytes;

  int? get _freeBytes => _model.conditions?.storageFreeBytes;

  /// The chosen size, or the largest smaller one that still fits.
  int? get _testBytes => fitsInStorage(_wanted, _freeBytes)
      ? _wanted
      : largestStorageChoice(_freeBytes, wanted: _wanted);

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
    final scope = AppScope.of(context);
    final directory = scope.checks.device.cacheDirectory;
    await _model.run(
      (token) => scope.storageCheck.run(directory, bytes, token),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final total = AppScope.of(context).checks.device.storageTotalBytes;
      final free = _freeBytes;
      final bytes = _testBytes;
      final result = _model.result;
      return TestScaffold(
        test: HardwareTest.storage,
        guided: widget.guided,
        viewModel: _model,
        // A run that found faults can only be failed or skipped.
        canJudge: result?.passed ?? false,
        measurements: () => integrityMeasurements(result),
        instructions:
            'Saves a large test file, reads it back from the storage chip, '
            'and compares every byte. The file is deleted afterwards.',
        children: [
          ReadingPanel(
            children: [
              ReadingRow(
                label: 'Usable storage',
                value: total == null ? null : formatBytes(total),
              ),
              ReadingRow(
                label: 'Free right now',
                value: free == null ? null : formatBytes(free),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          if (!_model.isRunning) ...[
            if (_model.isLoaded && bytes == null) ...[
              const Notice(
                message: 'Too little space is free. Delete something first.',
              ),
              const SizedBox(height: Space.m),
            ] else ...[
              Text('How much to test', style: context.type.titleMedium),
              const SizedBox(height: Space.s),
              Wrap(
                spacing: Space.s,
                children: [
                  for (final choice in DiagnosticsConfig.storageChoices)
                    ChoiceChip(
                      label: Text(formatBytes(choice)),
                      selected: choice == bytes,
                      onSelected: fitsInStorage(choice, free)
                          ? (_) => setState(() => _wanted = choice)
                          : null,
                    ),
                ],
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
                'This checks only the free space it wrote to, not files '
                'already on the phone.',
          ),
        ],
      );
    },
  );
}
