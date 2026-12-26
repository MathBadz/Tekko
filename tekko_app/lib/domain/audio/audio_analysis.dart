// Measures recorded audio: loudness, and whether a known tone is present.

import 'dart:math' as math;
import 'dart:typed_data';

const silenceDb = -96.0;
const _fullScale = 32768.0;

double _toDb(double amplitude) => amplitude <= 0
    ? silenceDb
    : math.max(silenceDb, 20 * math.log(amplitude) / math.ln10);

/// Average loudness relative to the loudest possible signal (0 dB).
double rmsDb(Int16List samples) {
  if (samples.isEmpty) return silenceDb;
  var sum = 0.0;
  for (final sample in samples) {
    final value = sample / _fullScale;
    sum += value * value;
  }
  return _toDb(math.sqrt(sum / samples.length));
}

double peakDb(Int16List samples) {
  var peak = 0;
  for (final sample in samples) {
    peak = math.max(peak, sample.abs());
  }
  return _toDb(peak / _fullScale);
}

/// Strength of one frequency, using the Goertzel algorithm.
double toneDb(Int16List samples, double hz, int sampleRate) {
  if (samples.isEmpty) return silenceDb;
  final omega = 2 * math.pi * hz / sampleRate;
  final coefficient = 2 * math.cos(omega);
  var previous = 0.0;
  var beforePrevious = 0.0;
  for (var i = 0; i < samples.length; i++) {
    // A Hann window keeps loud neighbouring sounds from leaking in.
    final window =
        0.5 - 0.5 * math.cos(2 * math.pi * i / math.max(1, samples.length - 1));
    final current =
        samples[i] / _fullScale * window +
        coefficient * previous -
        beforePrevious;
    beforePrevious = previous;
    previous = current;
  }
  final power =
      previous * previous +
      beforePrevious * beforePrevious -
      coefficient * previous * beforePrevious;
  // The window halves the amplitude, so scale by 4/N rather than 2/N.
  return _toDb(math.sqrt(math.max(0, power)) * 4 / samples.length);
}

/// Compares the tone with nearby frequencies in the same recording.
class ToneDetection {
  const ToneDetection({required this.toneLevelDb, required this.noiseLevelDb});

  factory ToneDetection.analyse(Int16List samples, double hz, int sampleRate) {
    final neighbours = [
      for (final ratio in _neighbourRatios)
        toneDb(samples, hz * ratio, sampleRate),
    ]..sort();
    return ToneDetection(
      toneLevelDb: toneDb(samples, hz, sampleRate),
      noiseLevelDb: neighbours[neighbours.length ~/ 2],
    );
  }

  static const _neighbourRatios = [0.71, 0.79, 0.87, 1.13, 1.27, 1.41, 1.58];

  /// Clear of ordinary room noise, still reachable by a small speaker.
  static const requiredMarginDb = 15.0;

  final double toneLevelDb;
  final double noiseLevelDb;

  double get marginDb => toneLevelDb - noiseLevelDb;
  bool get isDetected => marginDb >= requiredMarginDb;
}
