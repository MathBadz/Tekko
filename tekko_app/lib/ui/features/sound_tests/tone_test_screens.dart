// Speaker, earpiece, and vibration tests: press a button, judge by ear or feel.

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'tone_view_model.dart';

class SpeakersTestScreen extends StatelessWidget {
  const SpeakersTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  Widget build(BuildContext context) => _ToneTestScreen(
    test: HardwareTest.speakers,
    guided: guided,
    tones: const [TestTone.left, TestTone.right, TestTone.sweep],
    instructions:
        'Volume up, Bluetooth off. Each tone should be clear and come '
        'from its own end.',
  );
}

class EarpieceTestScreen extends StatelessWidget {
  const EarpieceTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  Widget build(BuildContext context) => _ToneTestScreen(
    test: HardwareTest.earpiece,
    guided: guided,
    tones: const [TestTone.earpiece],
    instructions:
        'The tone should be quiet, from the slot above the screen '
        'only. Loud means the main speaker is playing it.',
  );
}

class _ToneTestScreen extends StatefulWidget {
  const _ToneTestScreen({
    required this.test,
    required this.tones,
    required this.instructions,
    this.guided,
  });

  final HardwareTest test;
  final List<TestTone> tones;
  final String instructions;
  final GuidedStep? guided;

  @override
  State<_ToneTestScreen> createState() => _ToneTestScreenState();
}

class _ToneTestScreenState extends State<_ToneTestScreen> with OwnsListenables {
  late final _model = own(ToneViewModel(AppScope.of(context).platform));

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => TestScaffold(
      test: widget.test,
      guided: widget.guided,
      viewModel: _model,
      instructions: widget.instructions,
      canJudge: widget.tones.every(_model.hasPlayed),
      children: [
        ReadingPanel(
          children: [
            for (final tone in widget.tones)
              _ToneRow(
                tone: tone,
                isPlaying: _model.playing == tone,
                onPlay: () => _model.play(tone),
              ),
          ],
        ),
        if (widget.test == HardwareTest.speakers) ...[
          const SizedBox(height: Space.s),
          Text(
            'A phone with one speaker plays both from the same place',
            style: context.type.bodySmall,
          ),
        ],
      ],
    ),
  );
}

class _ToneRow extends StatelessWidget {
  const _ToneRow({
    required this.tone,
    required this.isPlaying,
    required this.onPlay,
  });

  final TestTone tone;
  final bool isPlaying;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tone.label, style: context.type.titleMedium),
              Text(tone.hint, style: context.type.bodyMedium),
            ],
          ),
        ),
        const SizedBox(width: Space.s),
        TextButton.icon(
          onPressed: onPlay,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(
            isPlaying ? 'Playing' : 'Play',
            semanticsLabel: '${isPlaying ? 'Playing' : 'Play'} ${tone.label}',
          ),
        ),
      ],
    ),
  );
}

class VibrationTestScreen extends StatefulWidget {
  const VibrationTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<VibrationTestScreen> createState() => _VibrationTestScreenState();
}

class _VibrationTestScreenState extends State<VibrationTestScreen>
    with OwnsListenables {
  late final _model = own(ToneViewModel(AppScope.of(context).platform));

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => TestScaffold(
      test: HardwareTest.vibration,
      guided: widget.guided,
      viewModel: _model,
      canJudge: _model.hasVibrated,
      instructions:
          'Hold the phone. The vibration should feel firm, with no '
          'rattle. If you feel nothing, check that vibration is on in the '
          'phone settings before you fail it.',
      children: [
        OutlinedButton.icon(
          onPressed: _model.vibrate,
          icon: const Icon(Icons.vibration_rounded),
          label: Text(_model.hasVibrated ? 'Vibrate again' : 'Vibrate'),
        ),
      ],
    ),
  );
}
