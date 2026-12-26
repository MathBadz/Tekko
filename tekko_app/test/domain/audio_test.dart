// Tone generation and detection.

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/audio/audio_analysis.dart';
import 'package:tekko_app/domain/audio/tone_generator.dart';

const _length = Duration(milliseconds: 400);

Int16List _mono(Int16List stereo) =>
    Int16List.fromList([for (var i = 0; i < stereo.length; i += 2) stereo[i]]);

Int16List _noise(int length, double gain) {
  final random = Random(7);
  return Int16List.fromList([
    for (var i = 0; i < length; i++)
      ((random.nextDouble() * 2 - 1) * gain * 32767).round(),
  ]);
}

void main() {
  test('a left tone leaves the right channel silent', () {
    final samples = generateTone(
      const ToneSpec(
        startHz: 440,
        duration: _length,
        channel: ToneChannel.left,
      ),
    );
    final left = [for (var i = 0; i < samples.length; i += 2) samples[i]];
    final right = [for (var i = 1; i < samples.length; i += 2) samples[i]];
    expect(left.any((s) => s != 0), isTrue);
    expect(right.every((s) => s == 0), isTrue);
  });

  test('tones start and end quietly so they do not click', () {
    final samples = generateTone(
      const ToneSpec(startHz: 1000, duration: _length),
    );
    expect(samples.first.abs(), lessThan(50));
    expect(samples.last.abs(), lessThan(50));
  });

  test('tone level is measured accurately', () {
    final samples = _mono(
      generateTone(const ToneSpec(startHz: 1000, duration: _length, gain: 0.5)),
    );
    expect(toneDb(samples, 1000, toneSampleRate), closeTo(-6, 0.7));
  });

  test('a quiet tone is found under louder room noise', () {
    final tone = _mono(
      generateTone(
        const ToneSpec(startHz: 1000, duration: _length, gain: 0.05),
      ),
    );
    final noise = _noise(tone.length, 0.1);
    final mixed = Int16List.fromList([
      for (var i = 0; i < tone.length; i++) tone[i] + noise[i],
    ]);
    expect(
      ToneDetection.analyse(mixed, 1000, toneSampleRate).isDetected,
      isTrue,
    );
  });

  test('noise, silence, and the wrong tone are not detected', () {
    final wrong = _mono(
      generateTone(const ToneSpec(startHz: 2600, duration: _length)),
    );
    for (final samples in [_noise(19200, 0.3), Int16List(19200), wrong]) {
      expect(
        ToneDetection.analyse(samples, 1000, toneSampleRate).isDetected,
        isFalse,
      );
    }
  });

  test('silence and an empty recording report the floor', () {
    expect(rmsDb(Int16List(100)), silenceDb);
    expect(peakDb(Int16List(0)), silenceDb);
  });
}
