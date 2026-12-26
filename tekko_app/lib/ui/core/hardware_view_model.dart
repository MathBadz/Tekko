// Shared behaviour for screens that talk to hardware: error text, permissions,
// and safety against updates after the screen has closed.

import 'package:flutter/foundation.dart';

import '../../data/services/platform_service.dart';

abstract class HardwareViewModel extends ChangeNotifier {
  HardwareViewModel(this.platform);

  final PlatformService platform;
  String? _problem;
  bool _needsSettings = false;
  bool _isDisposed = false;

  /// What went wrong, in words for the user.
  String? get problem => _problem;

  /// True when only the phone's Settings can fix [problem].
  bool get needsSettings => _needsSettings;

  @protected
  bool get isDisposed => _isDisposed;

  /// Runs [action] and turns hardware errors into [problem].
  @protected
  Future<void> guard(Future<void> Function() action) async {
    _problem = null;
    _needsSettings = false;
    try {
      await action();
    } on HardwareUnavailable catch (error) {
      _problem = error.message;
    }
    notifyListeners();
  }

  @protected
  Future<bool> ensurePermission(AppPermission permission, String reason) async {
    final state = await platform.requestPermission(permission);
    if (state.isGranted) return true;
    _needsSettings = state == PermissionState.blocked;
    _problem = _needsSettings
        ? '$reason Permission is turned off for Tekko.'
        : '$reason Allow it to run this test.';
    return false;
  }

  /// Shows a problem that did not come out of [guard].
  @protected
  void showProblem(String message) {
    _problem = message;
    notifyListeners();
  }

  Future<void> openSettings() => guard(platform.openSettings);

  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

/// Lets a screen create a view model once and dispose it with the screen.
mixin OwnsListenables {
  final _owned = <ChangeNotifier>[];

  T own<T extends ChangeNotifier>(T notifier) {
    _owned.add(notifier);
    return notifier;
  }

  void disposeOwned() {
    for (final notifier in _owned) {
      notifier.dispose();
    }
  }
}
