// Plays test tones and vibration, and tracks which one is playing.

import 'dart:async';

import '../../../data/services/platform_service.dart';
import '../../../domain/audio/tone_generator.dart';
import '../../core/hardware_view_model.dart';

enum TestTone {
  left(
    'Left or bottom speaker',
    'Tone in the left channel only',
    ToneSpec(
      startHz: 880,
      duration: Duration(milliseconds: 1500),
      channel: ToneChannel.left,
    ),
  ),
  right(
    'Right or top speaker',
    'Tone in the right channel only',
    ToneSpec(
      startHz: 880,
      duration: Duration(milliseconds: 1500),
      channel: ToneChannel.right,
    ),
  ),
  sweep(
    'Full range sweep',
    'Low to high; listen for buzzing',
    ToneSpec(startHz: 120, endHz: 14000, duration: Duration(seconds: 6)),
  ),
  earpiece(
    'Play in the earpiece',
    'Hold the phone to your ear',
    ToneSpec(startHz: 1000, duration: Duration(seconds: 3), gain: 0.5),
    route: AudioRoute.earpiece,
  );

  const TestTone(
    this.label,
    this.hint,
    this.spec, {
    this.route = AudioRoute.speaker,
  });

  final String label;
  final String hint;
  final ToneSpec spec;
  final AudioRoute route;
}

class ToneViewModel extends HardwareViewModel {
  ToneViewModel(super.platform);

  static const _vibration = Duration(milliseconds: 1200);

  final _played = <TestTone>{};
  TestTone? _playing;
  bool _hasVibrated = false;
  Timer? _endTimer;

  TestTone? get playing => _playing;
  bool get hasVibrated => _hasVibrated;
  bool hasPlayed(TestTone tone) => _played.contains(tone);

  Future<void> play(TestTone tone) => guard(() async {
    _endTimer?.cancel();
    await platform.playAudio(
      generateTone(tone.spec),
      sampleRate: toneSampleRate,
      channels: 2,
      route: tone.route,
    );
    _played.add(tone);
    _playing = tone;
    _endTimer = Timer(tone.spec.duration, () {
      _playing = null;
      notifyListeners();
    });
  });

  Future<void> vibrate() => guard(() async {
    await platform.vibrate(_vibration);
    _hasVibrated = true;
  });

  @override
  void dispose() {
    _endTimer?.cancel();
    if (_playing != null) unawaited(platform.stopAudio());
    super.dispose();
  }
}
