// Live preview and a test photo from the back or front cameras.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/camera.dart';
import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'camera_view_models.dart';
import 'photo_viewer.dart';

const _pictureHeight = 360.0;

/// Enough for the thumbnail on the page; the zoom view decodes the whole photo.
const _thumbnailDecodeWidth = 900;

class CameraTestScreen extends StatefulWidget {
  const CameraTestScreen({super.key, required this.facing, this.guided});

  final CameraFacing facing;
  final GuidedStep? guided;

  @override
  State<CameraTestScreen> createState() => _CameraTestScreenState();
}

class _CameraTestScreenState extends State<CameraTestScreen>
    with OwnsListenables {
  late final _model = own(
    CameraViewModel(AppScope.of(context).platform, widget.facing),
  );
  late final AppLifecycleListener _lifecycle;

  bool get _isFront => widget.facing == CameraFacing.front;

  @override
  void initState() {
    super.initState();
    // The preview is drawn upright, so the screen is held that way.
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(_model.pause()),
      onShow: () => unawaited(_model.resume()),
    );
    unawaited(_model.start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    disposeOwned();
    unawaited(SystemChrome.setPreferredOrientations(const []));
    super.dispose();
  }

  Map<String, String> _measurements() {
    final isOnlyOne = _model.cameras.length == 1;
    return {
      for (final (index, camera) in _model.cameras.indexed)
        if (_model.photoFrom(camera) case final photo?) ...{
          isOnlyOne ? 'Photo' : 'Photo, camera ${index + 1}': photo.size,
          if (photo.focus case final focus?)
            isOnlyOne ? 'Focus' : 'Focus, camera ${index + 1}': focus.label,
        },
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final preview = _model.preview;
      final photo = _model.photo;
      return TestScaffold(
        test: _isFront ? HardwareTest.frontCamera : HardwareTest.rearCamera,
        guided: widget.guided,
        viewModel: _model,
        measurements: _measurements,
        canJudge: _model.hasPhoto,
        instructions: _isFront
            ? 'Wipe the glass, take a photo of your face, and look for blur, '
                  'spots, lines, or odd colours.'
            : 'Point at something with fine detail and take a photo. Look for '
                  'blur, spots, lines, or odd colours.',
        children: [
          if (_model.cameras.length > 1) ...[
            _cameraChoice(),
            const SizedBox(height: Space.m),
          ],
          if (preview != null) ...[
            _Framed(
              aspectRatio: preview.aspectRatio,
              child: Texture(textureId: preview.textureId),
            ),
            const SizedBox(height: Space.m),
            OutlinedButton.icon(
              onPressed: _model.isBusy ? null : _model.takePhoto,
              icon: const Icon(Icons.photo_camera_rounded),
              label: const Text('Take photo'),
            ),
          ] else if (_model.isBusy)
            Text('Opening the camera', style: context.type.bodyMedium)
          else
            OutlinedButton.icon(
              onPressed: _model.start,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Open camera'),
            ),
          if (photo != null) ...[
            const SectionTitle('Your photo'),
            Semantics(
              button: true,
              label: 'Zoom into the photo',
              child: GestureDetector(
                onTap: () => openPhoto(context, photo),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: _pictureHeight),
                  child: Image.memory(
                    photo.bytes,
                    cacheWidth: _thumbnailDecodeWidth,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.s),
            Text('Tap the photo to zoom.', style: context.type.bodyMedium),
            const SizedBox(height: Space.m),
            ReadingPanel(
              children: [
                ReadingRow(label: 'Photo size', value: photo.size),
                ReadingRow(label: 'Focus', value: photo.focus?.label),
              ],
            ),
          ],
          if (!_isFront) ...[
            const SizedBox(height: Space.m),
            Text(
              'Some phones list several lenses as one camera. Check zoom '
              'levels in the phone\'s own camera app too.',
              style: context.type.bodyMedium,
            ),
          ],
        ],
      );
    },
  );

  Widget _cameraChoice() => Wrap(
    spacing: Space.s,
    children: [
      for (final (index, camera) in _model.cameras.indexed)
        ChoiceChip(
          label: Text('Camera ${index + 1}'),
          selected: camera.id == _model.selected?.id,
          onSelected: _model.isBusy ? null : (_) => _model.select(camera),
        ),
    ],
  );
}

/// The live picture, no taller than leaves room for the buttons.
class _Framed extends StatelessWidget {
  const _Framed({required this.aspectRatio, required this.child});

  final double aspectRatio;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _pictureHeight),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
      ),
    ),
  );
}
