// Reads the phone's details and keeps the changing ones current.

import 'dart:async';

import '../../../domain/device_summary.dart';
import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../../domain/models/device_info.dart';
import '../../core/hardware_view_model.dart';

class DetailsViewModel extends HardwareViewModel {
  DetailsViewModel(super.platform, {required this.device});

  final DeviceInfo device;

  List<DetailSection> _sections = const [];
  Timer? _timer;
  bool _isReading = false;

  List<DetailSection> get sections => _sections;

  Future<void> start() async {
    await refresh();
    if (isDisposed) return;
    _timer = Timer.periodic(
      DiagnosticsConfig.detailsRefresh,
      (_) => unawaited(refresh()),
    );
  }

  Future<void> refresh() async {
    // A slow phone must not pile up requests.
    if (_isReading) return;
    _isReading = true;
    await guard(() async {
      try {
        _sections = describeDevice(
          device,
          await platform.conditions(),
          await platform.deviceDetails(),
        );
      } finally {
        _isReading = false;
      }
    });
  }

  Future<void> share() => guard(
    () => platform.shareText(buildDetailsText(device.displayName, _sections)),
  );

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
