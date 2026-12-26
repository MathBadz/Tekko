// Holds one camera open at a time for test photos, and switches the flash.

import 'dart:async';

import '../../../data/services/platform_service.dart';
import '../../../domain/models/camera.dart';
import '../../core/hardware_view_model.dart';

class CameraViewModel extends HardwareViewModel {
  CameraViewModel(super.platform, this.facing);

  final CameraFacing facing;

  List<CameraSource> _cameras = const [];
  CameraSource? _selected;
  CameraPreviewInfo? _preview;
  final _photos = <String, CameraPhoto>{};
  bool _isBusy = false;
  bool _isPaused = false;

  List<CameraSource> get cameras => _cameras;
  CameraSource? get selected => _selected;
  CameraPreviewInfo? get preview => _preview;

  /// The latest photo from the camera now selected.
  CameraPhoto? get photo => _photos[_selected?.id];
  CameraPhoto? photoFrom(CameraSource camera) => _photos[camera.id];
  bool get hasPhoto => _photos.isNotEmpty;
  bool get isBusy => _isBusy;

  Future<void> start() => _exclusively(() async {
    final all = await platform.cameras();
    _cameras = all.where((camera) => camera.facing == facing).toList();
    if (_cameras.isEmpty) {
      throw HardwareUnavailable(
        'Android lists no ${facing.name} camera on this phone.',
      );
    }
    const reason = 'Tekko needs the camera to test it.';
    if (!await ensurePermission(AppPermission.camera, reason)) return;
    await _open(_selected ?? _cameras.first);
  });

  Future<void> select(CameraSource camera) => _exclusively(() => _open(camera));

  Future<void> takePhoto() => _exclusively(() async {
    final camera = _selected;
    if (camera == null || _preview == null) return;
    _photos[camera.id] = await platform.takePhoto();
  });

  /// Releases the camera while the app is out of sight.
  Future<void> pause() async {
    _isPaused = true;
    if (_preview == null) return;
    _preview = null;
    await guard(platform.closeCamera);
  }

  Future<void> resume() {
    _isPaused = false;
    return start();
  }

  Future<void> _open(CameraSource camera) async {
    if (isDisposed || _isPaused) return;
    _selected = camera;
    _preview = null;
    notifyListeners();
    final preview = await platform.openCamera(camera.id);
    // The screen may have closed while the camera was opening.
    if (isDisposed || _isPaused) return platform.closeCamera();
    _preview = preview;
  }

  /// Ignores a second request while the camera is still busy with the first.
  Future<void> _exclusively(Future<void> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    notifyListeners();
    await guard(action);
    _isBusy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(guard(platform.closeCamera));
    super.dispose();
  }
}

class FlashViewModel extends HardwareViewModel {
  FlashViewModel(super.platform);

  bool _isOn = false;
  bool _wasOn = false;

  bool get isOn => _isOn;

  /// True once the light has been switched on, so there is something to judge.
  bool get wasOn => _wasOn;

  Future<void> toggle() => _set(!_isOn);

  Future<void> turnOff() async {
    if (_isOn) await _set(false);
  }

  Future<void> _set(bool enabled) => guard(() async {
    await platform.setFlash(enabled: enabled);
    _isOn = enabled;
    _wasOn = _wasOn || enabled;
  });

  @override
  void dispose() {
    unawaited(turnOff());
    super.dispose();
  }
}
