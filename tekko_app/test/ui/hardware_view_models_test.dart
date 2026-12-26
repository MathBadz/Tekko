// What the hardware view models do when a screen closes early or a try is
// stopped.

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/data/services/platform_service.dart';
import 'package:tekko_app/domain/models/biometric.dart';
import 'package:tekko_app/domain/models/camera.dart';
import 'package:tekko_app/ui/features/camera_tests/camera_view_models.dart';
import 'package:tekko_app/ui/features/controls/biometric_view_model.dart';
import 'package:tekko_app/ui/features/radio_tests/radio_view_models.dart';

import '../support/fake_platform.dart';

void main() {
  late FakePlatform platform;

  setUp(() => platform = FakePlatform());
  tearDown(() => platform.directory.deleteSync(recursive: true));

  test('GPS does not start without permission', () async {
    platform.permission = PermissionState.blocked;
    final model = GpsViewModel(platform);
    await model.start();
    expect(model.needsSettings, isTrue);
    expect(platform.calls, isNot(contains('watchGps')));
    model.dispose();
    expect(platform.calls, isNot(contains('stopGps')));
  });

  test('a screen closed while starting leaves nothing running', () async {
    final model = GpsViewModel(platform);
    final starting = model.start();
    model.dispose();
    await starting;
    final watched = platform.calls.lastIndexOf('watchGps');
    expect(platform.calls.lastIndexOf('stopGps'), greaterThan(watched));
  });

  test('a camera is not opened once its screen has closed', () async {
    final model = CameraViewModel(platform, CameraFacing.back);
    final starting = model.start();
    model.dispose();
    await starting;
    expect(platform.calls, isNot(contains('openCamera.0')));
  });

  test('stopping a later try does not undo an accepted one', () async {
    final model = BiometricViewModel(platform);
    await model.tryUnlock();
    platform.unlock = const UnlockAttempt(isAccepted: false);
    await model.tryUnlock();
    expect(model.attempt?.isAccepted, isTrue);
    model.dispose();
  });
}
