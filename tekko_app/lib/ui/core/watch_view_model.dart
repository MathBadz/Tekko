// For tests that watch the phone: start a watcher, read it on a timer, and stop
// it when the screen closes.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/platform_service.dart';
import '../../domain/diagnostics/diagnostics_config.dart';
import 'hardware_view_model.dart';

abstract class WatchViewModel<T> extends HardwareViewModel {
  WatchViewModel(super.platform);

  Timer? _timer;
  T? _reading;
  bool _isWatching = false;
  bool _isReading = false;

  /// The latest reading, or null before the first one.
  T? get reading => _reading;

  /// Starts the watcher. False when it could not start, such as without a
  /// permission.
  @protected
  Future<bool> open() async => true;

  @protected
  Future<T> read();

  @protected
  Future<void> close() async {}

  /// Sees every reading as it arrives.
  @protected
  void onReading(T reading) {}

  Future<void> start() async {
    if (_isWatching) return;
    _isWatching = true;
    var isOpen = false;
    await guard(() async {
      isOpen = await open();
      if (isOpen) _take(await read());
    });
    if (!isOpen) {
      _isWatching = false;
    } else if (!_isWatching || isDisposed) {
      // The screen closed while the watcher was starting.
      await guard(close);
    } else {
      _timer = Timer.periodic(
        DiagnosticsConfig.watchRefresh,
        (_) => unawaited(_poll()),
      );
    }
  }

  /// Safe to call when nothing is being watched.
  Future<void> stop() async {
    if (!_isWatching) return;
    _isWatching = false;
    _timer?.cancel();
    _timer = null;
    await guard(close);
  }

  Future<void> _poll() async {
    if (_isReading) return;
    _isReading = true;
    try {
      _take(await read());
      notifyListeners();
    } on HardwareUnavailable catch (error) {
      await stop();
      showProblem(error.message);
    } finally {
      _isReading = false;
    }
  }

  void _take(T reading) {
    _reading = reading;
    onReading(reading);
  }

  @override
  void dispose() {
    unawaited(stop());
    super.dispose();
  }
}
