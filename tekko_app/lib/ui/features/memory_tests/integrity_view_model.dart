// Runs a RAM or storage test and follows its progress.

import 'dart:async';

import '../../../data/services/isolate_worker.dart';
import '../../../data/services/platform_service.dart';
import '../../../domain/models/device_info.dart';
import '../../../domain/models/integrity.dart';
import '../../core/hardware_view_model.dart';

class IntegrityViewModel extends HardwareViewModel {
  IntegrityViewModel(super.platform);

  CancelToken? _token;
  DeviceConditions? _conditions;
  bool _isLoaded = false;
  IntegrityResult? _result;
  double _progress = 0;
  String _step = '';

  bool get isRunning => _token != null;
  IntegrityResult? get result => _result;
  double get progress => _progress;
  String get step => _step;

  /// Free memory and space, read before a run to decide how much to test.
  DeviceConditions? get conditions => _conditions;
  bool get isLoaded => _isLoaded;

  Future<void> loadConditions() => guard(() async {
    try {
      _conditions = await platform.conditions();
    } finally {
      _isLoaded = true;
    }
  });

  Future<void> run(
    Stream<CheckProgress> Function(CancelToken token) check,
  ) async {
    if (isRunning) return;
    final token = _token = CancelToken();
    _result = null;
    _progress = 0;
    _step = 'Preparing';
    notifyListeners();
    await guard(() async {
      try {
        await platform.keepAwake(enabled: true);
        await for (final update in check(token)) {
          _progress = update.fraction;
          _step = update.step;
          _result = update.result;
          notifyListeners();
        }
      } on BenchmarkCancelled {
        // Stopped by the user or by closing the screen.
      } on CheckNotRun catch (error) {
        throw HardwareUnavailable(error.message);
      } finally {
        _token = null;
        await platform.keepAwake(enabled: false);
      }
    });
  }

  void cancel() => _token?.cancel();

  @override
  void dispose() {
    cancel();
    super.dispose();
  }
}
