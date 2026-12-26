// Reads what unlock sensors there are and runs one try at a time.

import 'dart:async';

import '../../../domain/models/biometric.dart';
import '../../core/hardware_view_model.dart';

class BiometricViewModel extends HardwareViewModel {
  BiometricViewModel(super.platform);

  BiometricStatus? _status;
  UnlockAttempt? _attempt;
  bool _isWaiting = false;

  BiometricStatus? get status => _status;

  /// The most telling try so far: a later cancel does not undo a success.
  UnlockAttempt? get attempt => _attempt;
  bool get isWaiting => _isWaiting;

  Future<void> refresh() =>
      guard(() async => _status = await platform.biometricStatus());

  Future<void> tryUnlock() async {
    if (_isWaiting) return;
    _isWaiting = true;
    notifyListeners();
    await guard(() async {
      final latest = await platform.tryBiometric();
      final previous = _attempt;
      if (previous == null ||
          latest.didSenseSomething ||
          !previous.didSenseSomething) {
        _attempt = latest;
      }
    });
    _isWaiting = false;
    notifyListeners();
  }

  Future<void> openSecuritySettings() => guard(platform.openSecuritySettings);

  @override
  void dispose() {
    if (_isWaiting) unawaited(guard(platform.cancelBiometric));
    super.dispose();
  }
}
