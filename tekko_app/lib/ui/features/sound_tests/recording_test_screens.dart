// Microphone test and automatic speaker-to-microphone loop.

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'recording_view_models.dart';

class MicrophoneTestScreen extends StatefulWidget {
  const MicrophoneTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<MicrophoneTestScreen> createState() => _MicrophoneTestScreenState();
}

class _MicrophoneTestScreenState extends State<MicrophoneTestScreen>
    with OwnsListenables {
  late final _model = own(MicrophoneViewModel(AppScope.of(context).platform));

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final loudest = _model.loudestDb;
      final isBusy =
          _model.stage == MicrophoneStage.recording ||
          _model.stage == MicrophoneStage.playing;
      return TestScaffold(
        test: HardwareTest.microphone,
        guided: widget.guided,
        viewModel: _model,
        canJudge: _model.stage == MicrophoneStage.done,
        measurements: () => {
          if (loudest != null)
            'Loudest sound': '${loudest.toStringAsFixed(0)} dB',
        },
        instructions:
            'Record ${MicrophoneViewModel.recordFor.inSeconds} seconds '
            'of speech, then listen to it. It should be clear, without '
            'crackling or a muffled sound. The clip is not saved.',
        children: [
          OutlinedButton.icon(
            onPressed: isBusy ? null : _model.start,
            icon: const Icon(Icons.mic_rounded),
            label: Text(switch (_model.stage) {
              MicrophoneStage.idle => 'Record',
              MicrophoneStage.recording => 'Recording, speak now',
              MicrophoneStage.playing => 'Playing your recording',
              MicrophoneStage.done => 'Record again',
            }),
          ),
          const SizedBox(height: Space.l),
          _LevelMeter(level: _model.level),
          const SizedBox(height: Space.m),
          ReadingPanel(
            children: [
              ReadingRow(
                label: 'Loudest sound',
                value: loudest == null
                    ? 'Not recorded yet'
                    : '${loudest.toStringAsFixed(0)} dB',
              ),
            ],
          ),
        ],
      );
    },
  );
}

/// A row of squares that fill with loudness.
class _LevelMeter extends StatelessWidget {
  const _LevelMeter({required this.level});

  static const _cells = 20;

  final double level;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Microphone level',
    value: '${(level * 100).round()}%',
    child: Row(
      children: [
        for (var i = 0; i < _cells; i++)
          Expanded(
            child: Container(
              height: 28,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: i < level * _cells
                    ? context.colors.accent
                    : context.colors.line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    ),
  );
}

class AudioLoopTestScreen extends StatefulWidget {
  const AudioLoopTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<AudioLoopTestScreen> createState() => _AudioLoopTestScreenState();
}

class _AudioLoopTestScreenState extends State<AudioLoopTestScreen>
    with OwnsListenables {
  late final _model = own(AudioLoopViewModel(AppScope.of(context).platform));

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  String _toneLabel(int index) =>
      '${AudioLoopViewModel.frequencies[index].round()} Hz';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final detections = _model.detections;
      final hasPassed = _model.hasPassed;
      return TestScaffold(
        test: HardwareTest.audioLoop,
        guided: widget.guided,
        viewModel: _model,
        canJudge: detections != null,
        measurements: () => {
          for (final (index, d) in (detections ?? const []).indexed)
            _toneLabel(index): d.isDetected ? 'Heard' : 'Not heard',
        },
        instructions:
            'Set the volume to about three quarters and put the phone on '
            'the bench. It plays three tones and listens for them.',
        children: [
          OutlinedButton.icon(
            onPressed: _model.isRunning ? null : _model.run,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              _model.isRunning
                  ? 'Listening'
                  : detections == null
                  ? 'Start'
                  : 'Run again',
            ),
          ),
          if (detections != null) ...[
            const SizedBox(height: Space.l),
            Text(
              hasPassed!
                  ? 'Speaker and microphone both work'
                  : 'The tones were not heard clearly',
              style: context.type.titleLarge,
            ),
            const SizedBox(height: Space.s),
            Text(
              hasPassed
                  ? 'At least ${AudioLoopViewModel.requiredDetections} of '
                        '${detections.length} tones stood out from the room noise.'
                  : 'Raise the volume, move somewhere quieter, and run it again. '
                        'Then use the Speakers and Microphone tests to find which '
                        'part is at fault.',
              style: context.type.bodyMedium,
            ),
            const SizedBox(height: Space.m),
            ReadingPanel(
              children: [
                for (final (index, detection) in detections.indexed)
                  ReadingRow(
                    label: _toneLabel(index),
                    value:
                        '${detection.isDetected ? 'Heard' : 'Not heard'}, '
                        '${detection.marginDb.toStringAsFixed(0)} dB above noise',
                    valueColor: detection.isDetected
                        ? context.colors.pass
                        : context.colors.fail,
                  ),
              ],
            ),
          ],
        ],
      );
    },
  );
}
