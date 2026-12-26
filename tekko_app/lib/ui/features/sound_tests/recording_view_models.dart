// Microphone recording, and the automatic speaker-to-microphone loop.

import 'dart:async';
import 'dart:typed_data';

import '../../../data/services/platform_service.dart';
import '../../../domain/audio/audio_analysis.dart';
import '../../../domain/audio/tone_generator.dart';
import '../../core/hardware_view_model.dart';

enum MicrophoneStage { idle, recording, playing, done }

class MicrophoneViewModel extends HardwareViewModel {
  MicrophoneViewModel(super.platform);

  static const recordFor = Duration(seconds: 4);
  static const _levelInterval = Duration(milliseconds: 80);

  MicrophoneStage _stage = MicrophoneStage.idle;
  double _level = silenceDb;
  double? _loudest;
  Timer? _endTimer;

  MicrophoneStage get stage => _stage;

  /// From 0 (silence) to 1 (as loud as the phone can record).
  double get level => (1 - _level / silenceDb).clamp(0, 1);
  double? get loudestDb => _loudest;

  Future<void> start() => guard(() async {
    const reason = 'Tekko needs the microphone to record a short clip.';
    if (!await ensurePermission(AppPermission.microphone, reason)) return;
    await platform.startRecording();
    _stage = MicrophoneStage.recording;
    notifyListeners();
    final watch = Stopwatch()..start();
    while (watch.elapsed < recordFor && !isDisposed) {
      await Future<void>.delayed(_levelInterval);
      _level = await platform.recordingLevel();
      notifyListeners();
    }
    final recording = await platform.stopRecording();
    _level = silenceDb;
    _stage = MicrophoneStage.idle;
    if (isDisposed || recording.samples.isEmpty) return;
    _loudest = peakDb(recording.samples);
    await _playBack(recording);
  });

  Future<void> _playBack(Recording recording) async {
    await platform.playAudio(
      recording.samples,
      sampleRate: recording.sampleRate,
      channels: 1,
    );
    _stage = MicrophoneStage.playing;
    final length = Duration(
      milliseconds: recording.samples.length * 1000 ~/ recording.sampleRate,
    );
    _endTimer = Timer(length, () {
      _stage = MicrophoneStage.done;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _endTimer?.cancel();
    if (_stage == MicrophoneStage.playing) unawaited(platform.stopAudio());
    super.dispose();
  }
}

class AudioLoopViewModel extends HardwareViewModel {
  AudioLoopViewModel(super.platform);

  /// Low, middle, and high: a blocked grille usually loses the high tone first.
  static const frequencies = [500.0, 1000.0, 4000.0];

  /// One frequency may fall in a dip of a small speaker's response.
  static const requiredDetections = 2;

  static const _toneLength = Duration(milliseconds: 800);
  static const _leadIn = Duration(milliseconds: 400);
  static const _tail = Duration(milliseconds: 500);

  /// The middle of each tone, clear of playback delay and the next tone.
  static const _windowStart = Duration(milliseconds: 350);
  static const _windowLength = Duration(milliseconds: 350);

  bool _isRunning = false;
  List<ToneDetection>? _detections;

  bool get isRunning => _isRunning;
  List<ToneDetection>? get detections => _detections;

  bool? get hasPassed {
    final results = _detections;
    if (results == null) return null;
    return results.where((d) => d.isDetected).length >= requiredDetections;
  }

  Future<void> run() => guard(() async {
    const reason = 'Tekko needs the microphone to listen for its own tones.';
    if (!await ensurePermission(AppPermission.microphone, reason)) return;
    _isRunning = true;
    _detections = null;
    notifyListeners();
    try {
      await platform.startRecording();
      final clock = Stopwatch()..start();
      await Future<void>.delayed(_leadIn);
      final played = clock.elapsed;
      await platform.playAudio(
        _toneSequence(),
        sampleRate: toneSampleRate,
        channels: 2,
      );
      await Future<void>.delayed(_toneLength * frequencies.length + _tail);
      final recording = await platform.stopRecording();
      _detections = _analyse(recording, played);
    } finally {
      _isRunning = false;
    }
  });

  static Int16List _toneSequence() {
    final parts = [
      for (final hz in frequencies)
        generateTone(ToneSpec(startHz: hz, duration: _toneLength)),
    ];
    final joined = Int16List(parts.fold(0, (sum, part) => sum + part.length));
    var offset = 0;
    for (final part in parts) {
      joined.setAll(offset, part);
      offset += part.length;
    }
    return joined;
  }

  static List<ToneDetection> _analyse(Recording recording, Duration played) {
    int sampleAt(Duration time) =>
        (time.inMicroseconds * recording.sampleRate ~/ 1000000).clamp(
          0,
          recording.samples.length,
        );
    return [
      for (final (index, hz) in frequencies.indexed)
        ToneDetection.analyse(
          Int16List.sublistView(
            recording.samples,
            sampleAt(played + _toneLength * index + _windowStart),
            sampleAt(
              played + _toneLength * index + _windowStart + _windowLength,
            ),
          ),
          hz,
          recording.sampleRate,
        ),
    ];
  }

  @override
  void dispose() {
    if (_isRunning) unawaited(platform.stopAudio());
    super.dispose();
  }
}
