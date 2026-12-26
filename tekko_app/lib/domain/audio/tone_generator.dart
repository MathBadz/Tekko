// Builds test tones as 16-bit PCM so both platforms play identical audio.

import 'dart:math' as math;
import 'dart:typed_data';

enum ToneChannel { left, right, both }

class ToneSpec {
  const ToneSpec({
    required this.startHz,
    required this.duration,
    double? endHz,
    this.channel = ToneChannel.both,
    this.gain = 0.7,
  }) : endHz = endHz ?? startHz;

  final double startHz;
  final double endHz;
  final Duration duration;
  final ToneChannel channel;
  final double gain;
}

const toneSampleRate = 48000;
const _fadeSeconds = 0.012;
const _maxSample = 32767;

/// Returns interleaved stereo samples. Sweeps rise exponentially, which gives
/// every octave the same time.
Int16List generateTone(ToneSpec spec, {int sampleRate = toneSampleRate}) {
  final frames =
      spec.duration.inMicroseconds *
      sampleRate ~/
      Duration.microsecondsPerSecond;
  final samples = Int16List(frames * 2);
  final fadeFrames = math.max(1, (_fadeSeconds * sampleRate).round());
  final ratio = spec.endHz / spec.startHz;
  final playsLeft = spec.channel != ToneChannel.right;
  final playsRight = spec.channel != ToneChannel.left;
  var phase = 0.0;

  for (var i = 0; i < frames; i++) {
    final hz = spec.startHz * math.pow(ratio, i / frames);
    phase += 2 * math.pi * hz / sampleRate;
    if (phase > 2 * math.pi) phase -= 2 * math.pi;
    // Fading both ends avoids the click of a sudden start or stop.
    final edge = math.min(i, frames - 1 - i) / fadeFrames;
    final level = math.sin(phase) * spec.gain * math.min(1, edge);
    final sample = (level * _maxSample).round();
    if (playsLeft) samples[i * 2] = sample;
    if (playsRight) samples[i * 2 + 1] = sample;
  }
  return samples;
}
