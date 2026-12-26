// A camera the phone offers, its live picture, and a photo taken with it.

import 'dart:typed_data';

enum CameraFacing { back, front, external }

enum FocusState {
  focused('Locked on'),
  unfocused('Did not lock'),
  fixed('Fixed focus');

  const FocusState(this.label);

  final String label;
}

class CameraSource {
  const CameraSource({required this.id, required this.facing});

  factory CameraSource.fromMap(Map<Object?, Object?> map) => CameraSource(
    id: map['id']! as String,
    facing:
        CameraFacing.values.asNameMap()[map['facing']] ?? CameraFacing.external,
  );

  final String id;
  final CameraFacing facing;
}

class CameraPreviewInfo {
  const CameraPreviewInfo({required this.textureId, required this.aspectRatio});

  factory CameraPreviewInfo.fromMap(Map<Object?, Object?> map) =>
      CameraPreviewInfo(
        textureId: map['textureId']! as int,
        aspectRatio: (map['aspectRatio']! as num).toDouble(),
      );

  final int textureId;

  /// Width over height of the picture as it appears on screen.
  final double aspectRatio;
}

class CameraPhoto {
  const CameraPhoto({
    required this.bytes,
    required this.width,
    required this.height,
    this.focus,
  });

  factory CameraPhoto.fromMap(Map<Object?, Object?> map) => CameraPhoto(
    bytes: map['bytes']! as Uint8List,
    width: map['width']! as int,
    height: map['height']! as int,
    focus: FocusState.values.asNameMap()[map['focus']],
  );

  /// A JPEG. It is shown and then dropped, never saved.
  final Uint8List bytes;
  final int width;
  final int height;

  /// Null when the phone does not say.
  final FocusState? focus;

  String get size =>
      '$width × $height, ${(width * height / 1e6).toStringAsFixed(1)} MP';
}
